from __future__ import annotations

import json
import subprocess
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).parents[2]
REVIEW_VIEW_LUA = REPO_ROOT / "dot_config/nvim/lua/config/review_view.lua"
REVIEW_LUA = REPO_ROOT / "dot_config/nvim/lua/plugins/review.lua"
NVIM_CONFIG_DIR = REPO_ROOT / "dot_config/nvim"
SNACKS_DIR = Path.home() / ".local/share/nvim/lazy/snacks.nvim"
BASE_REVISION = "c3b3cb56e54fef3681052c58c220418b4b292bb3"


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


def write_reviews(root: Path, reviews: list[dict]) -> Path:
    review_dir = root / ".review"
    review_dir.mkdir(parents=True, exist_ok=True)
    yaml_path = review_dir / "review_comments.yaml"
    yaml_path.write_text(
        yaml.safe_dump({"reviews": reviews}, allow_unicode=True, sort_keys=False)
    )
    return yaml_path


def git(repo: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "-C", str(repo), *args],
        check=True,
        capture_output=True,
        text=True,
    ).stdout.strip()


def make_repo(tmp_path: Path) -> Path:
    repo = tmp_path / "repo"
    repo.mkdir()
    (repo / "sample.txt").write_text("one\ntwo\nthree\n")
    git(repo, "init")
    git(repo, "config", "user.name", "Review Test")
    git(repo, "config", "user.email", "review@example.com")
    git(repo, "add", "sample.txt")
    git(repo, "commit", "-m", "initial")
    return repo


def base_entry(entry_id: str, **overrides: object) -> dict:
    base = {
        "id": entry_id,
        "category": "must",
        "status": "pending",
        "file": "sample.txt",
        "relative_file": "sample.txt",
        "start_line": 1,
        "end_line": 1,
        "timestamp": "2026-01-01T00:00:00+0000",
        "comment": "the comment",
    }
    base.update(overrides)
    return base


def test_render_orders_legacy_keys_then_thread(tmp_path: Path) -> None:
    root = tmp_path / "repo"
    root.mkdir()
    write_reviews(
        root,
        [
            base_entry(
                "e1",
                resolution="the resolution",
                thread=[
                    {
                        "author": "human",
                        "at": "2026-01-02T00:00:00+0000",
                        "body": "human msg 1",
                    },
                    {
                        "author": "ai",
                        "at": "2026-01-03T00:00:00+0000",
                        "kind": "answer",
                        "body": "ai msg 1",
                    },
                    {
                        "author": "human",
                        "at": "2026-01-04T00:00:00+0000",
                        "body": "human msg 2",
                    },
                ],
            )
        ],
    )

    result = run_nvim(
        tmp_path,
        f"""
local view = dofile({str(REVIEW_VIEW_LUA)!r})
local entries = view.entries({str(root)!r})
assert(#entries == 1)
io.write(view.render(entries[1]))
vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr
    text = result.stdout

    positions = {
        name: text.index(needle)
        for name, needle in {
            "comment": "the comment",
            "resolution": "the resolution",
            "thread1": "human msg 1",
            "thread2": "ai msg 1",
            "thread3": "human msg 2",
        }.items()
    }
    ordered = [
        positions[n] for n in ["comment", "resolution", "thread1", "thread2", "thread3"]
    ]
    assert ordered == sorted(ordered), text

    # 見出し: 旧 resolution は時刻無し、thread の発言は時刻付き
    assert "## AI の対応\n" in text
    assert "## あなた · 2026-01-02 00:00" in text
    assert "## AI · 2026-01-03 00:00" in text
    assert "## あなた · 2026-01-04 00:00" in text
    # thread の最後が human なので、未対応の文言が出る
    assert "_AI はまだ対応していません_" in text


def test_render_marks_unanswered_when_last_message_is_human(tmp_path: Path) -> None:
    root = tmp_path / "repo"
    root.mkdir()
    write_reviews(
        root,
        [
            base_entry(
                "last-human",
                thread=[
                    {
                        "author": "ai",
                        "at": "2026-01-02T00:00:00+0000",
                        "kind": "resolution",
                        "body": "ai reply",
                    },
                    {
                        "author": "human",
                        "at": "2026-01-03T00:00:00+0000",
                        "body": "follow up",
                    },
                ],
            ),
            base_entry(
                "last-ai",
                thread=[
                    {
                        "author": "human",
                        "at": "2026-01-02T00:00:00+0000",
                        "body": "question",
                    },
                    {
                        "author": "ai",
                        "at": "2026-01-03T00:00:00+0000",
                        "kind": "resolution",
                        "body": "ai reply 2",
                    },
                ],
            ),
            base_entry(
                "invalid-thread-element",
                thread=[
                    {
                        "author": "human",
                        "at": "2026-01-02T00:00:00+0000",
                        "body": "question",
                    },
                    "not a table",
                    {"body": 123},
                ],
            ),
            base_entry("no-thread-pending", status="pending"),
        ],
    )

    result = run_nvim(
        tmp_path,
        f"""
local view = dofile({str(REVIEW_VIEW_LUA)!r})
local entries = view.entries({str(root)!r})
local by_id = {{}}
for _, e in ipairs(entries) do
  by_id[e.raw.id] = e
end
local out = {{}}
for _, id in ipairs({{ "last-human", "last-ai", "invalid-thread-element", "no-thread-pending" }}) do
  out[id] = view.render(by_id[id])
end
io.write(vim.json.encode(out))
vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr
    rendered = json.loads(result.stdout)

    assert "_AI はまだ対応していません_" in rendered["last-human"]
    assert "_AI はまだ対応していません_" not in rendered["last-ai"]
    assert "_AI の返答が YAML に記録されていません" not in rendered["last-ai"]
    # 不正な要素 (table でない / body が文字列でない) は表示せず、落ちない
    assert "not a table" not in rendered["invalid-thread-element"]
    assert "123" not in rendered["invalid-thread-element"]
    # 最後の有効な要素は human の "question" なので未対応の文言が出る
    assert "_AI はまだ対応していません_" in rendered["invalid-thread-element"]
    # thread が無い pending entry は従来どおり
    assert "_AI はまだ対応していません_" in rendered["no-thread-pending"]


def test_pick_items_use_thread_for_last_message_and_search(tmp_path: Path) -> None:
    repo = make_repo(tmp_path)
    write_reviews(
        repo,
        [
            base_entry(
                "with-thread",
                answer="old answer",
                thread=[
                    {
                        "author": "human",
                        "at": "2026-01-02T00:00:00+0000",
                        "body": "followup question",
                    },
                    {
                        "author": "ai",
                        "at": "2026-01-03T00:00:00+0000",
                        "kind": "answer",
                        "body": "final answer body",
                    },
                ],
            ),
            base_entry("legacy-only", start_line=2, end_line=2, answer="legacy answer"),
        ],
    )

    result = run_nvim(
        tmp_path,
        f"""
local view = dofile({str(REVIEW_VIEW_LUA)!r})
_G.Snacks = {{ picker = {{ pick = function(opts) _G.__captured = opts end }} }}
vim.fn.chdir({str(repo)!r})
view.pick()
local items = _G.__captured.finder()
local out = {{}}
for _, item in ipairs(items) do
  local fmt = _G.__captured.format(item)
  table.insert(out, {{
    id = item.entry.raw.id,
    text = item.text,
    last = fmt[#fmt][1],
  }})
end
io.write(vim.json.encode(out))
vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr
    items = {row["id"]: row for row in json.loads(result.stdout)}

    with_thread = items["with-thread"]
    assert with_thread["last"] == "AI: final answer body"
    assert "followup question" in with_thread["text"]
    assert "final answer body" in with_thread["text"]

    legacy_only = items["legacy-only"]
    assert legacy_only["last"] == "AI: legacy answer"


def test_reply_keys_are_registered(tmp_path: Path) -> None:
    assert SNACKS_DIR.exists(), f"snacks.nvim not found at {SNACKS_DIR}"

    # 実物の Snacks.picker.pick を使い、生成された picker の input / list
    # window の実バッファに割り当たったキーマップを確かめる (stub で捕まえた
    # opts だけでは、snacks が既定の insert キーマップと合成した結果は分からない)。
    result = run_nvim(
        tmp_path,
        f"""
local view = dofile({str(REVIEW_VIEW_LUA)!r})

-- pick 呼び出しには git worktree + yaml が要る
local repo = {str(tmp_path)!r} .. "/repo"
vim.fn.mkdir(repo, "p")
vim.fn.mkdir(repo .. "/.review", "p")
local f = io.open(repo .. "/.review/review_comments.yaml", "w")
f:write(table.concat({{
  "reviews:",
  "  - id: e1",
  "    category: must",
  "    status: pending",
  "    file: sample.txt",
  "    relative_file: sample.txt",
  "    start_line: 1",
  "    end_line: 1",
  "    comment: hello",
  "",
}}, "\\n"))
f:close()
vim.system({{ "git", "-C", repo, "init" }}):wait()
vim.fn.chdir(repo)

-- 実物を呼びつつ、生成された picker instance を横取りする (opts の差し替えはしない)
local orig_pick = Snacks.picker.pick
local captured
Snacks.picker.pick = function(opts)
  captured = orig_pick(opts)
  return captured
end

view.pick()
assert(captured, "picker was not created")
vim.wait(50)

local function keymap_lhs_set(buf, mode)
  local set = {{}}
  for _, k in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do
    set[k.lhs] = true
  end
  return set
end

local input_buf = captured.input.win.buf
local list_buf = captured.list.win.buf

local out = {{
  input_normal = keymap_lhs_set(input_buf, "n"),
  input_insert = keymap_lhs_set(input_buf, "i"),
  list_normal = keymap_lhs_set(list_buf, "n"),
}}
io.write(vim.json.encode(out))
vim.cmd("qa!")
""",
        with_snacks=True,
    )
    assert result.returncode == 0, result.stderr
    data = json.loads(result.stdout)

    assert "<C-R>" in data["input_normal"], data["input_normal"]
    assert "<C-R>" in data["list_normal"], data["list_normal"]
    # 返信の <c-r> は normal だけ。insert に割り当てると既定の <c-r>… を待たせる
    assert "<C-R>" not in data["input_insert"], data["input_insert"]

    # snacks 既定の insert 用 <c-r> 系 (lua/snacks/picker/config/defaults.lua:260-266:
    # <c-r># / <c-r>% / <c-r><c-a> / <c-r><c-f> / <c-r><c-l> / <c-r><c-p> / <c-r><c-w>)
    # が、normal 限定で足した <c-r> に消されず残っていること。
    default_insert_c_r_keys = {
        "<C-R>#",
        "<C-R>%",
        "<C-R><C-A>",
        "<C-R><C-F>",
        "<C-R><C-L>",
        "<C-R><C-P>",
        "<C-R><C-W>",
    }
    assert default_insert_c_r_keys & set(data["input_insert"]), data["input_insert"]

    # スレッド表示 float の r (実物の Snacks.win を使う)
    result2 = run_nvim(
        tmp_path,
        f"""
local view = dofile({str(REVIEW_VIEW_LUA)!r})

local repo = {str(tmp_path)!r} .. "/repo2"
vim.fn.mkdir(repo, "p")
local file_path = repo .. "/sample.txt"
local f = io.open(file_path, "w")
f:write("one\\ntwo\\n")
f:close()
vim.fn.mkdir(repo .. "/.review", "p")
local yf = io.open(repo .. "/.review/review_comments.yaml", "w")
yf:write(table.concat({{
  "reviews:",
  "  - id: e1",
  "    category: must",
  "    status: pending",
  "    file: " .. file_path,
  "    relative_file: sample.txt",
  "    start_line: 1",
  "    end_line: 1",
  "    comment: hello",
  "",
}}, "\\n"))
yf:close()
vim.system({{ "git", "-C", repo, "init" }}):wait()
vim.cmd("edit " .. vim.fn.fnameescape(file_path))
view.show()
vim.wait(50)

local buf = vim.api.nvim_get_current_buf()
local has_r = false
for _, k in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
  if k.lhs == "r" then
    has_r = true
  end
end
io.write(vim.json.encode({{ has_r = has_r }}))
vim.cmd("qa!")
""",
        with_snacks=True,
    )
    assert result2.returncode == 0, result2.stderr
    data2 = json.loads(result2.stdout)
    assert data2["has_r"] is True

    # <leader>rr は 01 で登録済み
    dofile_keys_desc(tmp_path)


def dofile_keys_desc(tmp_path: Path) -> None:
    result = run_nvim(
        tmp_path,
        f"""
local spec = dofile({str(REVIEW_LUA)!r})
local found = false
for _, k in ipairs(spec.keys) do
  if k[1] == "<leader>rr" then
    found = true
  end
end
assert(found, "<leader>rr not registered")
vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr


def test_render_without_thread_matches_base(tmp_path: Path) -> None:
    known = subprocess.run(
        ["git", "cat-file", "-e", f"{BASE_REVISION}^{{commit}}"], cwd=REPO_ROOT, capture_output=True
    )
    if known.returncode != 0:
        pytest.skip("the base revision is not in this clone")
    base_source = subprocess.run(
        ["git", "show", f"{BASE_REVISION}:dot_config/nvim/lua/config/review_view.lua"],
        cwd=REPO_ROOT,
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    base_lua = tmp_path / "review_view_base.lua"
    base_lua.write_text(base_source)

    root = tmp_path / "repo"
    root.mkdir()
    reviews = [
        base_entry("has-answer", answer="an answer"),
        base_entry(
            "resolution-and-validation",
            resolution="a resolution",
            validation="checked ok",
        ),
        base_entry("pending-no-reply", status="pending"),
        base_entry("awaiting-decision-no-reply", status="awaiting_decision"),
        base_entry(
            "resolved-by-human",
            status="resolved",
            resolved_by="human",
            resolved_at="2026-01-05T00:00:00+0000",
        ),
    ]
    write_reviews(root, reviews)

    result = run_nvim(
        tmp_path,
        f"""
local old = dofile({str(base_lua)!r})
local new = dofile({str(REVIEW_VIEW_LUA)!r})

local old_entries = old.entries({str(root)!r})
local new_entries = new.entries({str(root)!r})
assert(#old_entries == #new_entries)

local by_id_old, by_id_new = {{}}, {{}}
for _, e in ipairs(old_entries) do by_id_old[e.raw.id] = e end
for _, e in ipairs(new_entries) do by_id_new[e.raw.id] = e end

local out = {{}}
for id, _ in pairs(by_id_old) do
  out[id] = {{
    old_render = old.render(by_id_old[id]),
    new_render = new.render(by_id_new[id]),
  }}
end
io.write(vim.json.encode(out))
vim.cmd("qa!")
""",
    )
    assert result.returncode == 0, result.stderr
    rendered = json.loads(result.stdout)
    assert len(rendered) == len(reviews)
    for entry_id, pair in rendered.items():
        assert pair["old_render"] == pair["new_render"], entry_id

    # 一覧の format (last_message) も比較する
    result2 = run_nvim(
        tmp_path,
        f"""
local old = dofile({str(base_lua)!r})
local new = dofile({str(REVIEW_VIEW_LUA)!r})

local function capture(mod)
  _G.Snacks = {{ picker = {{ pick = function(opts) _G.__captured = opts end }} }}
  vim.fn.chdir({str(root)!r})
  mod.pick()
  local items = _G.__captured.finder()
  local out = {{}}
  for _, item in ipairs(items) do
    local fmt = _G.__captured.format(item)
    out[item.entry.raw.id] = {{ text = item.text, last = fmt[#fmt][1] }}
  end
  return out
end

vim.system({{ "git", "-C", {str(root)!r}, "init" }}):wait()
local old_out = capture(old)
local new_out = capture(new)
io.write(vim.json.encode({{ old = old_out, new = new_out }}))
vim.cmd("qa!")
""",
    )
    assert result2.returncode == 0, result2.stderr
    both = json.loads(result2.stdout)
    assert both["old"] == both["new"]
