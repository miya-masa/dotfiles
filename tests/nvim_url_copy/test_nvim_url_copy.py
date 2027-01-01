from __future__ import annotations

import base64
import json
import os
import pty
import re
import select
import subprocess
import time
from pathlib import Path

REPO_ROOT = Path(__file__).parents[2]
NVIM_CONFIG_DIR = REPO_ROOT / "dot_config/nvim"


def isolated_env(tmp_path: Path) -> dict[str, str]:
    # options.lua は HERDR_WORKSPACE_ID があると実機の
    # ~/.local/state/nvim/servers/ に socket と json を作るので、実環境から切り離す。
    env = {k: v for k, v in os.environ.items() if not k.startswith("HERDR_")}
    env["XDG_STATE_HOME"] = str(tmp_path / "state")
    return env


def run_nvim(tmp_path: Path, lua: str) -> subprocess.CompletedProcess[str]:
    script = tmp_path / "script.lua"
    prelude = f"vim.opt.rtp:prepend({str(NVIM_CONFIG_DIR)!r})\n"
    script.write_text(prelude + lua)
    return subprocess.run(
        ["nvim", "--headless", "-u", "NONE", "-l", str(script)],
        capture_output=True,
        text=True,
        check=False,
        env=isolated_env(tmp_path),
    )


def test_first_url_picks_first_url_and_trims_trailing_marks(tmp_path: Path) -> None:
    cases = {
        "see https://example.com/a?b=1 and http://other.example/": "https://example.com/a?b=1",
        "[link](https://example.com/x) after": "https://example.com/x",
        "末尾 https://example.com/p.": "https://example.com/p",
        "(https://example.com/q), next": "https://example.com/q",
        "<https://example.com/r>": "https://example.com/r",
        "no url here": None,
        "https:// only scheme": None,
        "詳細は（https://example.com/a）を参照": "https://example.com/a",
        "…merge_requests/1 https://example.com/mr/1。確認して": "https://example.com/mr/1",
        "リンクhttps://example.com/b、次": "https://example.com/b",
        "URL：https://example.com/c\u3000全角空白の後": "https://example.com/c",
        "「https://example.com/d」": "https://example.com/d",
        "**https://example.com/e**": "https://example.com/e",
        "|https://example.com/f|": "https://example.com/f",
        "https://en.wikipedia.org/wiki/Foo_(bar) です": "https://en.wikipedia.org/wiki/Foo_(bar)",
        "(see https://en.wikipedia.org/wiki/Foo_(bar))": "https://en.wikipedia.org/wiki/Foo_(bar)",
        "HTTPS://EXAMPLE.COM/h": "HTTPS://EXAMPLE.COM/h",
        "see https://example.com/o'brien now": "https://example.com/o'brien",
        "'https://example.com/i'.": "https://example.com/i",
        "~~https://example.com/s~~": "https://example.com/s",
        "[https://example.com/m](https://example.com/m)": "https://example.com/m",
    }
    lua = (
        "local m = require('config.url_copy')\n"
        f"local cases = vim.json.decode({json.dumps(json.dumps(list(cases)))})\n"
        "local out = {}\n"
        "for _, line in ipairs(cases) do out[#out + 1] = m.first_url(line) or vim.NIL end\n"
        "io.stdout:write(vim.json.encode(out))\n"
    )
    result = run_nvim(tmp_path, lua)
    assert result.returncode == 0, result.stderr
    assert json.loads(result.stdout) == list(cases.values())


def test_copy_line_url_sends_osc52_and_notifies(tmp_path: Path) -> None:
    lua = (
        "local sent = {}\n"
        "vim.g.clipboard = {\n"
        "  name = 'capture',\n"
        "  copy = { ['+'] = function(lines) sent[#sent + 1] = table.concat(lines, '\\n') end,\n"
        "           ['*'] = function() end },\n"
        "  paste = { ['+'] = function() return { {}, 'v' } end, ['*'] = function() return { {}, 'v' } end },\n"
        "}\n"
        "local notes = {}\n"
        "vim.notify = function(msg, level) notes[#notes + 1] = { msg, level } end\n"
        "local m = require('config.url_copy')\n"
        "vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'open https://example.com/a now', 'plain text' })\n"
        "vim.api.nvim_win_set_cursor(0, { 1, 0 })\n"
        "m.copy_line_url()\n"
        "vim.api.nvim_win_set_cursor(0, { 2, 0 })\n"
        "m.copy_line_url()\n"
        "io.stdout:write(vim.json.encode({ sent = sent, notes = notes }))\n"
    )
    result = run_nvim(tmp_path, lua)
    assert result.returncode == 0, result.stderr
    data = json.loads(result.stdout)
    # URL の無い行では clipboard への書き込みが起きない。
    assert data["sent"] == ["https://example.com/a"]
    assert data["notes"][0] == [
        "URL をクリップボードへ送りました: https://example.com/a",
        2,
    ]
    assert data["notes"][1][1] == 3
    assert "URL がありません" in data["notes"][1][0]


def drive_tui(tmp_path: Path, lines: list[str], keys: list[bytes]) -> bytes:
    # 実際の TUI nvim を pty で起動して打鍵し、端末へ書かれたバイト列を返す。
    init = tmp_path / "init.lua"
    init.write_text(
        "vim.g.mapleader = ' '\n"
        f"vim.opt.rtp:prepend({str(NVIM_CONFIG_DIR)!r})\n"
        f"dofile({str(NVIM_CONFIG_DIR / 'lua/config/options.lua')!r})\n"
        f"dofile({str(NVIM_CONFIG_DIR / 'lua/config/keymaps.lua')!r})\n"
        f"vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.json.decode({json.dumps(json.dumps(lines))}))\n"
    )
    env = isolated_env(tmp_path)
    env["TERM"] = "xterm-256color"
    pid, fd = pty.fork()
    if pid == 0:
        try:
            os.execvpe("nvim", ["nvim", "-u", str(init), "-i", "NONE"], env)
        finally:
            os._exit(127)
    out = b""

    def pump(seconds: float) -> None:
        nonlocal out
        end = time.time() + seconds
        while time.time() < end:
            ready, _, _ = select.select([fd], [], [], 0.05)
            if ready:
                try:
                    out += os.read(fd, 65536)
                except OSError:
                    return

    try:
        pump(1.5)
        # 起動時に端末の応答待ちの警告が出ることがあるので閉じておく。
        # 警告が無い時は Enter で 1 行下がるので、先頭へ戻す。
        os.write(fd, b"\rgg")
        pump(0.5)
        for key in keys:
            os.write(fd, key)
            pump(1.0)
        os.write(fd, b":qa!\r")
        pump(0.5)
    finally:
        try:
            os.kill(pid, 9)
        except ProcessLookupError:
            pass
        os.waitpid(pid, 0)
        os.close(fd)
    return out


def test_leader_yu_in_tui_writes_osc52_only_for_url_lines(tmp_path: Path) -> None:
    # 実際の打鍵から端末への OSC 52 までを通す。URL の後ろに全角の括弧が続く行、
    # URL の無い行の順に <leader>yu を押す。
    out = drive_tui(
        tmp_path,
        ["MR（https://example.com/mr/1）を見て", "plain"],
        [b" yu", b"j yu"],
    )
    payloads = re.findall(rb"\x1b\]52;c;([A-Za-z0-9+/=]*)\x1b\\", out)
    assert [base64.b64decode(p) for p in payloads] == [b"https://example.com/mr/1"]
