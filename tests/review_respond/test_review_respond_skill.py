from __future__ import annotations

import json
import re
from pathlib import Path

SKILL_PATH = (
    Path(__file__).resolve().parents[2]
    / "dot_agents"
    / "skills"
    / "review-respond"
    / "SKILL.md"
)

_REPLY_KEYS = {"answer", "resolution", "validation", "thread"}


def _skill_text() -> str:
    return SKILL_PATH.read_text(encoding="utf-8")


def test_skill_documents_thread_protocol() -> None:
    text = _skill_text()
    for token in (
        "append-message",
        "--expect-thread-len",
        "thread",
        "thread-<",
        "skipped",
        "GitLab 未同期",
    ):
        assert token in text, f"SKILL.md is missing required token: {token}"

    # qの回答も (Publish時だけでなく) append-message でthreadへai発言を足すたび
    # GitLabへ返信する共通規則を参照している (D19: Publish手順への限定を禁止)。
    q_section = text.split("### q", 1)[1].split("## Publish", 1)[0]
    assert "GitLab同期は「GitLab同期（thread往復）」節を参照" in q_section


def test_skill_defaults_to_local_only() -> None:
    text = _skill_text()
    # 既定ではMRへ新しく出さず、依頼文で求めた時だけ同期する。
    assert "## MR同期の既定" in text
    assert "既定はlocal-only" in text
    assert "標準動作" not in text
    # 既にMRへ出たthreadは既定でも閉じ、skippedはdiscussion_idが無いentryにだけ付ける。
    assert "MR に出済みの" in text.split("---", 2)[1]
    assert "`gitlab.discussion_id`が無いentryにだけ`gitlab.mode: skipped`" in text
    assert "各entryに`gitlab.mode: skipped`" not in text


def test_skill_does_not_write_reply_keys_via_yaml_patch() -> None:
    text = _skill_text()
    assert "answerやresolutionなどの自由文を含む更新" not in text

    json_blocks = re.findall(r"```json\n(.*?)```", text, flags=re.DOTALL)
    for block in json_blocks:
        parsed = json.loads(block)
        assert isinstance(parsed, dict)
        assert not (_REPLY_KEYS & parsed.keys())
