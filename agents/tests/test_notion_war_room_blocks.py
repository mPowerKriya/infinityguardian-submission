"""Notion war room page blocks must not inject demo findings in production mode."""

from __future__ import annotations

import os

from agents.tools.notion_client import NotionClient, _demo_mode_enabled


def test_demo_mode_disabled_by_default(monkeypatch) -> None:
    monkeypatch.delenv("DEMO_MODE", raising=False)
    assert _demo_mode_enabled() is False


def test_production_blocks_are_factual_stub(monkeypatch) -> None:
    monkeypatch.delenv("DEMO_MODE", raising=False)
    client = NotionClient()
    blocks = client._war_room_detail_blocks("cba93a9b-3b57-4d52-8714-8f026b9825b5")
    text = str(blocks)
    assert "BGP route flap" not in text
    assert "synthetic hypotheses" in text.lower() or "not pre-filled" in text.lower()


def test_demo_blocks_labeled_when_demo_mode(monkeypatch) -> None:
    monkeypatch.setenv("DEMO_MODE", "true")
    client = NotionClient()
    blocks = client._demo_war_room_detail_blocks("run-demo")
    text = str(blocks)
    assert "Demo" in text
    assert "BGP route flap" in text
