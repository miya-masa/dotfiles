"""xfer (dot_local/bin/executable_xfer) の挙動テスト。

実マシン・クラウドには触れない。rclone は tmp_path に置いた stub に差し替え、
受け取った argv を JSON Lines で記録して、xfer が組み立てた行き先を検証する。
"""

from __future__ import annotations

import json
import os
import subprocess
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[2]
XFER = REPO_ROOT / "dot_local" / "bin" / "executable_xfer"

STUB_RCLONE = """#!/usr/bin/env python3
import json, os, sys
with open(os.environ["XFER_TEST_LOG"], "a", encoding="utf-8") as f:
    f.write(json.dumps({"argv": sys.argv[1:], "env": sorted(k for k in os.environ if k.startswith("RCLONE_") or k == "XDG_CONFIG_HOME")}) + "\\n")
if sys.argv[1:2] == ["listremotes"]:
    print("gd:")
"""


@pytest.fixture
def env(tmp_path: Path) -> dict[str, str]:
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    rclone = bin_dir / "rclone"
    rclone.write_text(STUB_RCLONE, encoding="utf-8")
    rclone.chmod(0o755)

    home = tmp_path / "home"
    (home / ".ssh" / "conf.d").mkdir(parents=True)
    (home / ".ssh" / "config").write_text(
        "Host mac\n  HostName mac.example\nHost *\n  ServerAliveInterval 30\n",
        encoding="utf-8",
    )
    (home / ".ssh" / "conf.d" / "10_devbox.conf").write_text(
        "Host devbox other\n", encoding="utf-8"
    )

    return {
        "PATH": f"{bin_dir}:{os.environ['PATH']}",
        "HOME": str(home),
        "XFER_TEST_LOG": str(tmp_path / "rclone.jsonl"),
    }


def run(
    env: dict[str, str], *args: str, extra_env: dict[str, str] | None = None
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["bash", str(XFER), *args],
        env={**env, **(extra_env or {})},
        capture_output=True,
        text=True,
        check=False,
    )


def calls(env: dict[str, str]) -> list[dict]:
    log = Path(env["XFER_TEST_LOG"])
    if not log.exists():
        return []
    return [json.loads(line) for line in log.read_text(encoding="utf-8").splitlines()]


def transfer_argvs(env: dict[str, str]) -> list[list[str]]:
    return [c["argv"] for c in calls(env) if c["argv"][:1] != ["listremotes"]]


def test_ls_ssh_host_builds_sftp_target(env):
    result = run(env, "ls", "mac:Downloads")
    assert result.returncode == 0, result.stderr
    assert transfer_argvs(env) == [
        [
            "lsf",
            ":sftp,ssh='ssh mac':Downloads",
            "--max-depth",
            "1",
            "--log-level",
            "ERROR",
        ]
    ]


def test_ls_host_from_conf_d(env):
    assert run(env, "ls", "other:").returncode == 0
    assert transfer_argvs(env) == [
        ["lsf", ":sftp,ssh='ssh other':", "--max-depth", "1", "--log-level", "ERROR"]
    ]


def test_ls_rclone_remote_is_passed_as_is(env):
    assert run(env, "ls", "gd:reports/").returncode == 0
    assert transfer_argvs(env) == [
        ["lsf", "gd:reports/", "--max-depth", "1", "--log-level", "ERROR"]
    ]


@pytest.mark.parametrize(
    "arg", ["nosuch:x", "mac", "mac,ssh=x:y", "a;b:x", ":sftp,ssh='x':y", "*:x"]
)
def test_rejects_unknown_or_malformed_name(env, arg):
    result = run(env, "ls", arg)
    assert result.returncode == 2
    assert transfer_argvs(env) == []


def test_path_after_name_cannot_inject_options(env):
    assert run(env, "ls", "mac:x,ssh='touch /tmp/pwn':").returncode == 0
    assert transfer_argvs(env)[0][1] == ":sftp,ssh='ssh mac':x,ssh='touch /tmp/pwn':"


def test_put_copies_then_checks_with_local_path_prefixed(env):
    result = run(env, "put", "a:b.txt", "mac:Downloads/")
    assert result.returncode == 0, result.stderr
    target = ":sftp,ssh='ssh mac':Downloads/"
    assert transfer_argvs(env) == [
        ["copy", "./a:b.txt", target],
        ["check", "./a:b.txt", target, "--one-way"],
    ]


def test_put_local_connection_string_is_treated_as_local(env):
    assert run(env, "put", ":sftp,ssh='touch /tmp/pwn':x", "mac:/tmp/").returncode == 0
    assert transfer_argvs(env)[0][1] == "./:sftp,ssh='touch /tmp/pwn':x"


def test_get_keeps_absolute_local_dir(env):
    assert run(env, "get", "gd:a.pdf", "/tmp/out").returncode == 0
    assert transfer_argvs(env) == [
        ["copy", "gd:a.pdf", "/tmp/out"],
        ["check", "gd:a.pdf", "/tmp/out", "--one-way"],
    ]


def test_dry_run_only_copies_with_dry_run(env):
    assert run(env, "put", "f.txt", "gd:x/", "--dry-run").returncode == 0
    assert transfer_argvs(env) == [["copy", "./f.txt", "gd:x/", "--dry-run"]]


@pytest.mark.parametrize(
    "args",
    [
        ["put", "f.txt", "gd:x/", "--dryrun"],
        ["put", "f.txt", "gd:x/", "-n"],
        ["put", "f.txt", "gd:x/", "--dry-run", "extra"],
        ["get", "gd:a"], ["put", "", "gd:x/"], ["get", "gd:a", ""],
        ["ls", "gd:", "extra"],
        ["rm", "gd:a"],
    ],
)
def test_rejects_wrong_arguments_without_transfer(env, args):
    assert run(env, *args).returncode == 2
    assert transfer_argvs(env) == []


def test_clears_rclone_and_xdg_environment(env):
    result = run(
        env,
        "ls",
        "gd:",
        extra_env={
            "RCLONE_SFTP_SSH": "touch /tmp/pwn",
            "RCLONE_CONFIG": "/tmp/evil.conf",
            "XDG_CONFIG_HOME": "/tmp/evil",
        },
    )
    assert result.returncode == 0
    assert all(c["env"] == [] for c in calls(env))


def test_unreadable_conf_d_entry_does_not_hide_main_config_hosts(env):
    (Path(env["HOME"]) / ".ssh" / "conf.d" / "subdir").mkdir()
    assert run(env, "ls", "mac:").returncode == 0


def test_empty_conf_d_keeps_main_config_hosts(env):
    for f in (Path(env["HOME"]) / ".ssh" / "conf.d").iterdir():
        f.unlink()
    assert run(env, "ls", "mac:").returncode == 0


STUB_ARGV = """#!/usr/bin/env python3
import json, os, sys
with open(os.environ["XFER_TEST_LOG"], "a", encoding="utf-8") as f:
    f.write(json.dumps([os.path.basename(sys.argv[0]), *sys.argv[1:]]) + "\\n")
"""


@pytest.fixture
def hand_env(env: dict[str, str]) -> dict[str, str]:
    """xfer sync / open 用。libexec の実体を HOME に置き、rsync と ssh を argv の記録に差し替える。"""
    for name in ("rsync", "ssh"):
        stub = Path(env["PATH"].split(":")[0]) / name
        stub.write_text(STUB_ARGV, encoding="utf-8")
        stub.chmod(0o755)
    libexec = Path(env["HOME"]) / ".local" / "libexec"
    libexec.mkdir(parents=True)
    for name in ("xfer-sync", "xfer-open"):
        target = libexec / name
        target.write_bytes((REPO_ROOT / "dot_local" / "libexec" / f"executable_{name}").read_bytes())
        target.chmod(0o755)
    return env


def argvs(env: dict[str, str]) -> list[list[str]]:
    return [json.loads(line) for line in Path(env["XFER_TEST_LOG"]).read_text(encoding="utf-8").splitlines()]


def test_sync_passes_the_rest_of_the_arguments_through(hand_env: dict[str, str]) -> None:
    res = run(hand_env, "sync", "push", "./a b/", "--to", "devbox", "--dest", "/srv/x", "--", "--delete", "--dry-run")
    assert res.returncode == 0, res.stderr
    [argv] = argvs(hand_env)
    assert argv[0] == "rsync"
    assert argv[-5:] == ["--delete", "--dry-run", "--", "./a b/", "devbox:/srv/x"]


def test_sync_without_a_subcommand_takes_src_and_dst(hand_env: dict[str, str]) -> None:
    assert run(hand_env, "sync", "src/", "devbox:/srv/").returncode == 0
    assert argvs(hand_env)[0][-3:] == ["--", "src/", "devbox:/srv/"]


def test_open_sends_the_file_then_runs_the_command_there(hand_env: dict[str, str], tmp_path: Path) -> None:
    page = tmp_path / "page.html"
    page.write_text("x", encoding="utf-8")
    res = run(hand_env, "open", "--host", "devbox", "open -a Safari", str(page))
    assert res.returncode == 0, res.stderr
    sync, ssh = argvs(hand_env)
    assert sync[0] == "rsync" and sync[-2:] == [str(page), "devbox:/var/tmp/"]
    assert ssh == ["ssh", "devbox", "open -a Safari /var/tmp/page.html"]
