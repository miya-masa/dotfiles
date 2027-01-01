"""rm-scoped: /tmp/claude の配下だけを、失われるものが無い時に消すこと（AC7）。"""

import os
import subprocess
import tempfile
from pathlib import Path

import pytest

SCRIPT = Path(
    os.environ.get(
        "RM_SCOPED",
        Path(__file__).resolve().parents[2] / "dot_local/bin/executable_rm-scoped",
    )
)
TMP_ROOT = Path("/tmp/claude")

pytestmark = pytest.mark.skipif(not TMP_ROOT.is_dir(), reason="/tmp/claude が無い")


@pytest.fixture
def work():
    """/tmp/claude の下のテスト用ディレクトリ（テストが消し残したら Python で片付ける）"""
    d = Path(tempfile.mkdtemp(prefix="rm-scoped-test-", dir=TMP_ROOT))
    yield d
    subprocess.run(["chmod", "-R", "u+w", str(d)], check=False)
    import shutil

    shutil.rmtree(d, ignore_errors=True)


def run(path):
    return subprocess.run(
        ["bash", str(SCRIPT), str(path)], capture_output=True, text=True
    )


def git(cwd, *args):
    env = dict(
        os.environ,
        GIT_AUTHOR_NAME="t",
        GIT_AUTHOR_EMAIL="t@example.com",
        GIT_COMMITTER_NAME="t",
        GIT_COMMITTER_EMAIL="t@example.com",
        GIT_CONFIG_GLOBAL="/dev/null",
        GIT_CONFIG_SYSTEM="/dev/null",
    )
    subprocess.run(
        ["git", "-C", str(cwd), *args], check=True, capture_output=True, env=env
    )


def pushed_clone(work, outside):
    """remote（/tmp/claude の外の bare）へ push 済みの clone を work/clone に作る"""
    origin = outside / "origin.git"
    subprocess.run(["git", "init", "-q", "--bare", str(origin)], check=True)
    clone = work / "clone"
    subprocess.run(["git", "init", "-q", "-b", "main", str(clone)], check=True)
    (clone / "a.txt").write_text("a\n")
    git(clone, "add", "a.txt")
    git(clone, "commit", "-q", "-m", "a")
    git(clone, "remote", "add", "origin", str(origin))
    git(clone, "push", "-q", "-u", "origin", "main")
    return clone


def test_AC7_plain_directory_and_file_are_removed(work):
    d = work / "dir"
    (d / "sub").mkdir(parents=True)
    (d / "sub/f.txt").write_text("x")
    f = work / "f.txt"
    f.write_text("x")
    assert run(d).returncode == 0
    assert run(f).returncode == 0
    assert not d.exists() and not f.exists()
    assert work.is_dir()


def test_AC7_tmp_root_itself_is_refused():
    r = run(TMP_ROOT)
    assert r.returncode == 1
    assert "許可した場所の外です" in r.stderr
    assert TMP_ROOT.is_dir()


def test_AC7_outside_the_tmp_root_is_refused(tmp_path):
    d = tmp_path / "x"
    d.mkdir()
    r = run(d)
    assert r.returncode == 1
    assert "許可した場所の外です" in r.stderr
    assert d.is_dir()


def test_AC7_symlink_inside_pointing_outside_only_unlinks(work, tmp_path):
    target = tmp_path / "keep"
    target.mkdir()
    (target / "f.txt").write_text("x")
    link = work / "link"
    link.symlink_to(target)
    assert run(link).returncode == 0
    assert not link.is_symlink()
    assert (target / "f.txt").read_text() == "x"


def test_AC7_symlink_outside_pointing_inside_is_refused(work, tmp_path):
    """外に置いたリンク越しには、指す先が /tmp/claude の配下でも消さない"""
    target = work / "t"
    target.mkdir()
    link = tmp_path / "link"
    link.symlink_to(target)
    r = run(link)
    assert r.returncode == 1
    assert "外に置いた symlink です" in r.stderr
    assert target.is_dir() and link.is_symlink()


def test_AC7_symlink_with_trailing_slash_only_unlinks(work, tmp_path):
    target = tmp_path / "keep"
    target.mkdir()
    link = work / "link"
    link.symlink_to(target)
    assert run(f"{link}/").returncode == 0
    assert not link.is_symlink()
    assert target.is_dir()


def test_AC7_pushed_clean_clone_is_removed(work, tmp_path):
    clone = pushed_clone(work, tmp_path)
    r = run(clone)
    assert r.returncode == 0, r.stderr
    assert not clone.exists()


def test_AC7_clone_with_unpushed_commit_is_refused(work, tmp_path):
    clone = pushed_clone(work, tmp_path)
    (clone / "b.txt").write_text("b\n")
    git(clone, "add", "b.txt")
    git(clone, "commit", "-q", "-m", "b")
    r = run(work)  # 配下にあっても拒む
    assert r.returncode == 1
    assert "remote に無い commit がある repo を含みます" in r.stderr
    assert (clone / "b.txt").exists()


def test_AC7_clone_with_uncommitted_change_is_refused(work, tmp_path):
    clone = pushed_clone(work, tmp_path)
    (clone / "untracked.txt").write_text("u\n")
    r = run(clone)
    assert r.returncode == 1
    assert "未コミットの変更がある repo を含みます" in r.stderr
    assert (clone / "untracked.txt").exists()


def test_AC7_clone_with_stash_is_refused(work, tmp_path):
    clone = pushed_clone(work, tmp_path)
    (clone / "a.txt").write_text("changed\n")
    git(clone, "stash", "push", "-q", "-m", "wip")
    r = run(clone)
    assert r.returncode == 1
    assert "stash がある repo を含みます" in r.stderr
    assert clone.is_dir()


def test_AC7_directory_containing_a_linked_worktree_is_refused(work, tmp_path):
    main = tmp_path / "main"
    subprocess.run(["git", "init", "-q", "-b", "main", str(main)], check=True)
    (main / "a.txt").write_text("a\n")
    git(main, "add", "a.txt")
    git(main, "commit", "-q", "-m", "a")
    wt = work / "nested/wt"
    wt.parent.mkdir()
    git(main, "worktree", "add", "-q", str(wt), "-b", "side")
    r = run(work / "nested")
    assert r.returncode == 1
    assert "linked worktree" in r.stderr
    assert (wt / "a.txt").exists()


def test_AC7_clone_that_owns_linked_worktrees_is_refused(work, tmp_path):
    clone = pushed_clone(work, tmp_path)
    git(
        clone,
        "worktree",
        "add",
        "-q",
        str(tmp_path / "wt"),
        "-b",
        "side",
        "origin/main",
    )
    r = run(clone)
    assert r.returncode == 1
    assert "linked worktree を持つ repo を含みます" in r.stderr
    assert clone.is_dir()


def test_AC7_path_inside_a_work_tree_is_refused(work, tmp_path):
    clone = pushed_clone(work, tmp_path)
    (clone / "build").mkdir()
    r = run(clone / "build")
    assert r.returncode == 1
    assert "git の作業ツリーの中です" in r.stderr
    assert (clone / "build").is_dir()


def test_AC7_bare_repo_is_refused(work):
    bare = work / "store/origin.git"
    bare.parent.mkdir()
    subprocess.run(["git", "init", "-q", "--bare", str(bare)], check=True)
    r = run(work / "store")
    assert r.returncode == 1
    assert "bare repo を含みます" in r.stderr
    assert bare.is_dir()


# macOS の realpath は -e を受け付けない。同じ shim を PATH の先に置いて、判定が変わらないことを見る


@pytest.fixture
def bsd_realpath(tmp_path):
    """-e を拒む realpath（macOS の BSD 版の代わり）を先頭に置いた PATH"""
    real = subprocess.run(
        ["bash", "-c", "command -v realpath"], capture_output=True, text=True, check=True
    ).stdout.strip()
    bindir = tmp_path / "bsd-bin"
    bindir.mkdir()
    shim = bindir / "realpath"
    shim.write_text(
        "#!/bin/sh\n"
        'case "$1" in -e) echo "realpath: illegal option -- e" >&2; exit 1;; esac\n'
        f'exec {real} "$@"\n'
    )
    shim.chmod(0o755)
    return dict(os.environ, PATH=f"{bindir}:{os.environ['PATH']}")


def run_with(path, env):
    return subprocess.run(
        ["bash", str(SCRIPT), str(path)], capture_output=True, text=True, env=env
    )


def test_AC5_without_realpath_e_removes_under_tmp_root(work, bsd_realpath):
    d = work / "d"
    d.mkdir()
    (d / "f.txt").write_text("x")
    r = run_with(d, bsd_realpath)
    assert r.returncode == 0, r.stderr
    assert not d.exists()


def test_AC5_without_realpath_e_refuses_outside(tmp_path, bsd_realpath):
    f = tmp_path / "keep.txt"
    f.write_text("x")
    r = run_with(f, bsd_realpath)
    assert r.returncode == 1
    assert "許可した場所の外です" in r.stderr
    assert f.exists()


def test_AC5_without_realpath_e_refuses_symlink_outside_pointing_inside(
    work, tmp_path, bsd_realpath
):
    target = work / "t"
    target.mkdir()
    link = tmp_path / "link"
    link.symlink_to(target)
    r = run_with(link, bsd_realpath)
    assert r.returncode == 1
    assert "外に置いた symlink です" in r.stderr
    assert target.is_dir() and link.is_symlink()


def test_AC5_without_realpath_e_unlinks_symlink_inside(work, tmp_path, bsd_realpath):
    target = tmp_path / "keep"
    target.mkdir()
    link = work / "link"
    link.symlink_to(target)
    r = run_with(link, bsd_realpath)
    assert r.returncode == 0, r.stderr
    assert not link.is_symlink() and target.is_dir()
