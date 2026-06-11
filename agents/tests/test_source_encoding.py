"""Regression: Python sources must be UTF-8 (not UTF-16 with embedded null bytes)."""

from __future__ import annotations

from pathlib import Path


def test_agent_python_sources_have_no_null_bytes() -> None:
    agents_root = Path(__file__).resolve().parent.parent
    offenders: list[str] = []
    for path in agents_root.rglob("*.py"):
        if ".pytest_cache" in path.parts:
            continue
        if b"\x00" in path.read_bytes():
            offenders.append(str(path.relative_to(agents_root)))
    assert not offenders, f"UTF-16/null-byte Python sources: {offenders}"
