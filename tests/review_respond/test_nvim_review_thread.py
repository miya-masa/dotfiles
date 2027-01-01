from __future__ import annotations

import subprocess
from pathlib import Path

import yaml

import gitlab_review_sync as sync

REVIEW_LUA = Path(__file__).parents[2] / "dot_config/nvim/lua/plugins/review.lua"
NVIM_CONFIG_DIR = Path(__file__).parents[2] / "dot_config/nvim"
SNACKS_DIR = Path.home() / ".local/share/nvim/lazy/snacks.nvim"


def git(repo: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "-C", str(repo), *args],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()


def make_repo(tmp_path: Path) -> tuple[Path, Path]:
    repo = tmp_path / "repo"
    repo.mkdir()
    file_path = repo / "sample.txt"
    file_path.write_text("one\ntwo\nthree\n")
    git(repo, "init")
    git(repo, "config", "user.name", "Review Test")
    git(repo, "config", "user.email", "review@example.com")
    git(repo, "add", "sample.txt")
    git(repo, "commit", "-m", "initial")
    return repo, file_path


def run_nvim(
    tmp_path: Path, lua: str, *, with_snacks: bool = False
) -> subprocess.CompletedProcess[str]:
    script = tmp_path / f"script_{abs(hash(lua))}.lua"
    prelude = f"vim.opt.rtp:prepend({str(NVIM_CONFIG_DIR)!r})\n"
    if with_snacks:
        prelude += (
            f"vim.opt.rtp:prepend({str(SNACKS_DIR)!r})\n_G.Snacks = require('snacks')\n"
        )
    script.write_text(prelude + lua)
    return subprocess.run(
        ["nvim", "--headless", "-u", "NONE", "-l", str(script)],
        capture_output=True,
        text=True,
        check=False,
    )


def save_comment(
    tmp_path: Path, file_path: Path, line: int, comment: str, category: str = "must"
) -> None:
    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
vim.api.nvim_win_set_cursor(0, {{ {line}, 0 }})
local range, err = spec._review.get_range_normal()
assert(range, err)
spec._review.save_yaml(range, {comment!r}, {category!r})
vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr


def test_reply_appends_human_message_and_sets_pending(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    save_comment(tmp_path, file_path, 2, "first")
    save_comment(tmp_path, file_path, 3, "second")

    yaml_path = repo / ".review/review_comments.yaml"
    document = yaml.safe_load(yaml_path.read_text())
    # GitLab スレッドが開いている状態にする (D6/D7: 返信は GitLab の状態を見ない)
    document["reviews"][0]["gitlab"] = {
        "discussion_id": "d1",
        "resolved": False,
        "mr_iid": 7,
    }
    document["reviews"][0]["status"] = "awaiting_decision"
    yaml_path.write_text(yaml.safe_dump(document, allow_unicode=True, sort_keys=False))

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
local buf = vim.api.nvim_get_current_buf()
view.refresh_buf(buf)
local entries = view.entries({str(repo)!r})
local target
for _, e in ipairs(entries) do
  if e.raw.gitlab ~= nil then
    target = e
  end
end
assert(target, "target entry not found")

local ns = vim.api.nvim_create_namespace("review_view")
local function mark_text_at(row)
  local marks = vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {{ details = true }})
  for _, m in ipairs(marks) do
    if m[2] == row then
      local virt = m[4].virt_text
      if virt then
        local text = ""
        for _, chunk in ipairs(virt) do
          text = text .. chunk[1]
        end
        return text
      end
    end
  end
  return nil
end

local target_row = target.raw.start_line - 1
local before = mark_text_at(target_row)
assert(before and before:find("あなたの番", 1, true), tostring(before))

local ok, reason = spec._review.reply(target, "reply body")
assert(ok, tostring(reason))
assert(reason == nil, tostring(reason))

local after = mark_text_at(target_row)
assert(after and after:find("AI待ち", 1, true), tostring(after))

vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr

    document = yaml.safe_load(yaml_path.read_text())
    target = None
    other = None
    for e in document["reviews"]:
        if e.get("gitlab") is not None:
            target = e
        else:
            other = e
    assert target is not None and other is not None

    assert target["status"] == "pending"
    assert len(target["thread"]) == 1
    assert target["thread"][0]["author"] == "human"
    assert target["thread"][0]["body"] == "reply body"
    assert target["gitlab"] == {"discussion_id": "d1", "resolved": False, "mr_iid": 7}

    assert other.get("thread") is None
    assert other["comment"].strip() == "second"
    assert other["status"] == "pending"


def test_reply_at_cursor_selects_one_of_multiple_entries(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    save_comment(tmp_path, file_path, 2, "first")
    save_comment(tmp_path, file_path, 2, "second")

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
vim.api.nvim_win_set_cursor(0, {{ 2, 0 }})

local candidates = view.cursor_entries()
assert(#candidates == 2)

-- Snacks.win を経由せずに選択とその後の書き込みだけを確かめる
spec._review.open_reply = function(e)
  local ok, reason = spec._review.reply(e, "chosen reply")
  assert(ok, tostring(reason))
end
vim.ui.select = function(items, _opts, on_choice)
  io.write("CHOSEN_ID=" .. tostring(items[2].raw.id) .. "\\n")
  on_choice(items[2])
end

spec._review.reply_at_cursor()
vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr

    chosen_id = None
    for line in result.stdout.splitlines():
        if line.startswith("CHOSEN_ID="):
            chosen_id = line.removeprefix("CHOSEN_ID=")
    assert chosen_id, result.stdout

    yaml_path = repo / ".review/review_comments.yaml"
    reviews = yaml.safe_load(yaml_path.read_text())["reviews"]
    chosen = None
    others = []
    for e in reviews:
        if e["id"] == chosen_id:
            chosen = e
        else:
            others.append(e)
    assert chosen is not None
    assert others
    assert chosen.get("thread")
    assert chosen["thread"][0]["body"] == "chosen reply"
    assert all(not other.get("thread") for other in others)


def test_reply_rejects_entry_without_id(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    review_dir = repo / ".review"
    review_dir.mkdir()
    yaml_path = review_dir / "review_comments.yaml"
    yaml_path.write_text(
        "reviews:\n"
        "  - category: must\n"
        "    status: pending\n"
        f"    file: {file_path}\n"
        "    relative_file: sample.txt\n"
        "    start_line: 1\n"
        "    end_line: 1\n"
        "    comment: legacy\n"
    )
    before = yaml_path.read_text()

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
local entries = view.entries({str(repo)!r})
assert(#entries == 1)
local target = entries[1]

local wins_before = #vim.api.nvim_list_wins()
spec._review.open_reply(target)
assert(#vim.api.nvim_list_wins() == wins_before, "float should not open for id-less entry")

local ok, reason = spec._review.reply(target, "abc")
assert(ok == false)
assert(reason == "no_id", tostring(reason))

vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr
    assert yaml_path.read_text() == before


def test_reply_rejects_changed_entry(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    save_comment(tmp_path, file_path, 2, "first")
    yaml_path = repo / ".review/review_comments.yaml"

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
local entries = view.entries({str(repo)!r})
local target = entries[1]

-- 表示後に外部プロセスが status を書き換えたことにする
local f = io.open({str(yaml_path)!r}, "r")
local raw = f:read("*a")
f:close()
local changed = raw:gsub('status: "pending"', 'status: "awaiting_decision"')
local w = io.open({str(yaml_path)!r}, "w")
w:write(changed)
w:close()

local ok, reason = spec._review.reply(target, "should not apply")
assert(ok == false)
assert(reason == "stale", tostring(reason))

local f2 = io.open({str(yaml_path)!r}, "r")
local after = f2:read("*a")
f2:close()
assert(after == changed, "YAML changed on stale reject")

vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr


def test_reply_float_keeps_body_on_failure(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    save_comment(tmp_path, file_path, 2, "first")
    review_dir = repo / ".review"
    lock_dir = review_dir / ".lock"
    yaml_path = review_dir / "review_comments.yaml"

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
local entries = view.entries({str(repo)!r})
local target = entries[1]

spec._review.open_reply(target)
local buf = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_lines(buf, 0, -1, false, {{ "pending reply body" }})

assert(vim.fn.mkdir({str(lock_dir)!r}) == 1)

local before_yaml_f = io.open({str(yaml_path)!r}, "r")
local before_yaml = before_yaml_f:read("*a")
before_yaml_f:close()

local wins_before = #vim.api.nvim_list_wins()
vim.cmd("stopinsert")
-- ERROR レベルの vim.notify は :normal 経由の実行を例外として伝播させるが、
-- ここで確かめたいのは float と本文の状態なので握りつぶす。
pcall(vim.cmd, "normal " .. vim.api.nvim_replace_termcodes("<CR>", true, false, true))

assert(#vim.api.nvim_list_wins() == wins_before, "float should stay open on busy failure")
assert(vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_is_loaded(buf), "float buffer should survive")
local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
assert(table.concat(lines, "\\n") == "pending reply body", table.concat(lines, "|"))

local after_yaml_f = io.open({str(yaml_path)!r}, "r")
local after_yaml = after_yaml_f:read("*a")
after_yaml_f:close()
assert(after_yaml == before_yaml, "YAML changed while busy")

vim.fn.delete({str(lock_dir)!r}, "d")
vim.cmd("qa!")
""",
        with_snacks=True,
    )
    assert result.returncode == 0, result.stderr


def test_reply_body_round_trips_through_helper_and_pyyaml(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    save_comment(tmp_path, file_path, 2, "first")
    yaml_path = repo / ".review/review_comments.yaml"

    body = "line1\tline2\r\n---\n- item\n@mention"
    expected_body = "line1\tline2\n---\n- item\n@mention"

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
local entries = view.entries({str(repo)!r})
local target = entries[1]

local ok, reason = spec._review.reply(target, {body!r})
assert(ok, tostring(reason))

vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr

    document_via_pyyaml = yaml.safe_load(yaml_path.read_text())
    entry_via_pyyaml = document_via_pyyaml["reviews"][0]
    assert entry_via_pyyaml["thread"][0]["body"] == expected_body

    document_via_helper = sync.load_review_document(yaml_path, sync.Runner())
    entry_via_helper = sync.find_entry(document_via_helper, entry_via_pyyaml["id"])
    assert entry_via_helper["thread"][0]["body"] == expected_body


def test_reply_reopens_resolved_entry(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    save_comment(tmp_path, file_path, 2, "first")
    yaml_path = repo / ".review/review_comments.yaml"

    document = yaml.safe_load(yaml_path.read_text())
    document["reviews"][0]["status"] = "resolved"
    document["reviews"][0]["resolved_by"] = "ai"
    document["reviews"][0]["resolved_at"] = "2026-01-01T00:00:00+0000"
    document["reviews"][0]["gitlab"] = {"discussion_id": "d1", "resolved": True}
    yaml_path.write_text(yaml.safe_dump(document, allow_unicode=True, sort_keys=False))

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
local entries = view.entries({str(repo)!r})
local target = entries[1]
assert(target.status == "resolved")

local ok, reason = spec._review.reply(target, "reopen via reply")
assert(ok, tostring(reason))
assert(reason == nil)

vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr

    entry = yaml.safe_load(yaml_path.read_text())["reviews"][0]
    assert entry["status"] == "pending"
    assert "resolved_by" not in entry
    assert "resolved_at" not in entry
    assert entry["thread"][0]["author"] == "human"
    assert entry["thread"][0]["body"] == "reopen via reply"
    assert entry["gitlab"] == {"discussion_id": "d1", "resolved": True}


def test_resolve_and_reopen_ignore_gitlab_state(tmp_path: Path) -> None:
    repo, file_path = make_repo(tmp_path)
    save_comment(tmp_path, file_path, 2, "first")
    save_comment(tmp_path, file_path, 3, "second")
    yaml_path = repo / ".review/review_comments.yaml"

    document = yaml.safe_load(yaml_path.read_text())
    # 1件目: GitLab スレッドが開いている未解決 entry (resolve を試す)
    document["reviews"][0]["gitlab"] = {"discussion_id": "d1", "resolved": False}
    # 2件目: AI が resolve した (resolved_by が無い) entry (reopen を試す)
    document["reviews"][1]["status"] = "resolved"
    document["reviews"][1]["resolved_by"] = "ai"
    document["reviews"][1]["resolved_at"] = "2026-01-01T00:00:00+0000"
    yaml_path.write_text(yaml.safe_dump(document, allow_unicode=True, sort_keys=False))

    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local view = require("config.review_view")
vim.cmd("edit " .. vim.fn.fnameescape({str(file_path)!r}))
local entries = view.entries({str(repo)!r})
local to_resolve, to_reopen
for _, e in ipairs(entries) do
  if e.raw.gitlab ~= nil then to_resolve = e end
  if e.status == "resolved" then to_reopen = e end
end
assert(to_resolve, "resolve target not found")
assert(to_reopen, "reopen target not found")

spec._review.set_resolved(to_resolve, true)
spec._review.set_resolved(to_reopen, false)

vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr

    reviews = yaml.safe_load(yaml_path.read_text())["reviews"]
    resolved_entry = next(e for e in reviews if e.get("gitlab") is not None)
    reopened_entry = next(e for e in reviews if e.get("gitlab") is None)

    assert resolved_entry["status"] == "resolved"
    assert resolved_entry["resolved_by"] == "human"
    assert resolved_entry["gitlab"] == {"discussion_id": "d1", "resolved": False}

    assert reopened_entry["status"] == "pending"
    assert "resolved_by" not in reopened_entry
    assert "resolved_at" not in reopened_entry
