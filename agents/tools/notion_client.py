"""
Notion Client ΓÇö wraps direct Notion API calls for creating war room pages and querying compliance documents.
Uses standard HTTP requests via httpx.
"""

from __future__ import annotations

import logging
import os
import httpx
from typing import Any

logger = logging.getLogger("agents.tools.notion_client")


def _demo_mode_enabled() -> bool:
    return os.environ.get("DEMO_MODE", "").strip().lower() in ("1", "true", "yes")


class NotionClient:
    """Wrapper around Notion API endpoints."""

    def __init__(self):
        self.api_key = os.environ.get("NOTION_API_KEY")
        self.workspace_id = os.environ.get("NOTION_WORKSPACE_ID")
        self.war_room_db_id = os.environ.get("NOTION_WAR_ROOM_DATABASE_ID")
        self.qhse_flags_db_id = os.environ.get("NOTION_QHSE_FLAGS_DATABASE_ID")
        self.demo_projects_db_id = os.environ.get("NOTION_DEMO_PROJECTS_DATABASE_ID")

    def _get_headers(self) -> dict[str, str]:
        return {
            "Authorization": f"Bearer {self.api_key}",
            "Notion-Version": "2022-06-28",
            "Content-Type": "application/json",
        }

    def is_configured(self) -> bool:
        return bool(self.api_key)

    def _is_placeholder_url(self, url: str | None) -> bool:
        return bool(url and "notion.so/infinityguardian/war-room-" in url)

    async def _resolve_title_property(self, client: httpx.AsyncClient) -> str | None:
        override = os.environ.get("NOTION_WAR_ROOM_TITLE_PROPERTY", "").strip()
        if override:
            return override
        if not self.war_room_db_id:
            return None
        db_id = self.war_room_db_id.replace("-", "")
        res = await client.get(
            f"https://api.notion.com/v1/databases/{db_id}",
            headers=self._get_headers(),
        )
        if res.status_code != 200:
            logger.error("Notion GET database failed: %d %s", res.status_code, res.text)
            return None
        data = res.json()
        for name, schema in (data.get("properties") or {}).items():
            if schema.get("type") == "title":
                return name
        return None

    async def create_war_room_page(self, run_id: str, title: str) -> str | None:
        """
        Create a war room page in the war room database.
        Returns the page URL, or None if creation failed (never fabricates URLs).
        """
        if not self.api_key or not self.war_room_db_id:
            logger.warning("Notion API not configured (NOTION_API_KEY / NOTION_WAR_ROOM_DATABASE_ID).")
            return None

        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                title_prop = await self._resolve_title_property(client)
                if not title_prop:
                    logger.error("Could not resolve title property for war room database.")
                    return None

                db_id = self.war_room_db_id.replace("-", "")
                payload = {
                    "parent": {"database_id": db_id},
                    "properties": {
                        title_prop: {
                            "title": [{"text": {"content": title}}],
                        }
                    },
                }
                res = await client.post(
                    "https://api.notion.com/v1/pages",
                    json=payload,
                    headers=self._get_headers(),
                )
                if res.status_code == 200:
                    data = res.json()
                    notion_url = data.get("url")
                    if notion_url and not self._is_placeholder_url(notion_url):
                        page_id = data.get("id")
                        await self.append_war_room_details(page_id, run_id)
                        return notion_url
                else:
                    logger.error("Failed to create Notion page: %d %s", res.status_code, res.text)
        except Exception as exc:
            logger.error("Exception creating Notion war room page: %s", exc)

        return None

    def _war_room_detail_blocks(self, run_id: str) -> list[dict[str, Any]]:
        """Production-safe stub; demo findings only when DEMO_MODE is enabled."""
        if _demo_mode_enabled():
            return self._demo_war_room_detail_blocks(run_id)
        short_id = run_id[:8] if len(run_id) >= 8 else run_id
        return [
            {
                "object": "block",
                "type": "heading_1",
                "heading_1": {
                    "rich_text": [
                        {"type": "text", "text": {"content": "InfinityGuardian War Room"}}
                    ]
                },
            },
            {
                "object": "block",
                "type": "paragraph",
                "paragraph": {
                    "rich_text": [
                        {
                            "type": "text",
                            "text": {
                                "content": (
                                    f"SEV1 investigation run {short_id} instantiated. "
                                    "Live findings stream from agent_events in InfinityGuardian. "
                                    "This page is not pre-filled with synthetic hypotheses."
                                )
                            },
                        }
                    ]
                },
            },
            {
                "object": "block",
                "type": "paragraph",
                "paragraph": {
                    "rich_text": [
                        {
                            "type": "text",
                            "text": {
                                "content": (
                                    "Open the Operations Hub investigation board for domain progress, "
                                    "synthesis, and remediation approvals."
                                )
                            },
                        }
                    ]
                },
            },
        ]

    def _demo_war_room_detail_blocks(self, run_id: str) -> list[dict[str, Any]]:
        """Showcase-only content for offline demos (DEMO_MODE=true)."""
        return [
            {
                "object": "block",
                "type": "heading_1",
                "heading_1": {
                    "rich_text": [
                        {"type": "text", "text": {"content": "InfinityCommand Incident War Room (Demo)"}}
                    ]
                },
            },
            {
                "object": "block",
                "type": "paragraph",
                "paragraph": {
                    "rich_text": [
                        {
                            "type": "text",
                            "text": {
                                "content": (
                                    f"Demo war room for run {run_id}. "
                                    "Synthetic findings below — not written in production."
                                )
                            },
                        }
                    ]
                },
            },
            {
                "object": "block",
                "type": "heading_2",
                "heading_2": {
                    "rich_text": [{"type": "text", "text": {"content": "Domain Hypotheses (Demo)"}}]
                },
            },
            {
                "object": "block",
                "type": "bulleted_list_item",
                "bulleted_list_item": {
                    "rich_text": [
                        {"type": "text", "text": {"content": "Network Investigator: "}},
                        {
                            "type": "text",
                            "text": {
                                "content": "BGP route flap causing intermittent packet loss (demo)",
                                "annotations": {"italic": True},
                            },
                        },
                    ]
                },
            },
            {
                "object": "block",
                "type": "bulleted_list_item",
                "bulleted_list_item": {
                    "rich_text": [
                        {"type": "text", "text": {"content": "App Investigator: "}},
                        {
                            "type": "text",
                            "text": {
                                "content": "Memory leak in payment service v2.4.1 (demo)",
                                "annotations": {"italic": True},
                            },
                        },
                    ]
                },
            },
            {
                "object": "block",
                "type": "bulleted_list_item",
                "bulleted_list_item": {
                    "rich_text": [
                        {"type": "text", "text": {"content": "Infra Investigator: "}},
                        {
                            "type": "text",
                            "text": {
                                "content": "HVAC setpoint change triggered thermal throttling (demo)",
                                "annotations": {"italic": True},
                            },
                        },
                    ]
                },
            },
        ]

    async def append_war_room_details(self, page_id: str, run_id: str) -> None:
        """Append war room page blocks (factual stub in production, demo copy when DEMO_MODE=true)."""
        url = f"https://api.notion.com/v1/blocks/{page_id}/children"
        payload = {"children": self._war_room_detail_blocks(run_id)}

        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                res = await client.patch(url, json=payload, headers=self._get_headers())
                if res.status_code != 200:
                    logger.error("Failed to append blocks to Notion page: %d %s", res.status_code, res.text)
        except Exception as exc:
            logger.error("Exception appending Notion blocks: %s", exc)

    async def get_changed_pages(self) -> list[dict[str, Any]]:
        """Query the demo projects or workspace database for pages."""
        db_id = self.demo_projects_db_id or self.war_room_db_id
        if not self.api_key or not db_id:
            logger.warning("Notion API/database not configured for reading.")
            return []

        url = f"https://api.notion.com/v1/databases/{db_id}/query"
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                res = await client.post(url, json={}, headers=self._get_headers())
                if res.status_code == 200:
                    data = res.json()
                    return data.get("results", [])
                else:
                    logger.error("Failed to query Notion database: %d %s", res.status_code, res.text)
        except Exception as exc:
            logger.error("Exception querying Notion database: %s", exc)
        return []

    async def read_page_content(self, page_id: str) -> str:
        """Fetch the text content of a page by reading its block children."""
        if not self.api_key:
            return ""

        url = f"https://api.notion.com/v1/blocks/{page_id}/children"
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                res = await client.get(url, headers=self._get_headers())
                if res.status_code == 200:
                    data = res.json()
                    blocks = data.get("results", [])
                    texts = []
                    for block in blocks:
                        b_type = block.get("type")
                        if b_type and b_type in block:
                            rich_text = block[b_type].get("rich_text", [])
                            for rt in rich_text:
                                text_val = rt.get("text", {}).get("content")
                                if text_val:
                                    texts.append(text_val)
                    return "\n".join(texts)
                else:
                    logger.error("Failed to read Notion page children: %d %s", res.status_code, res.text)
        except Exception as exc:
            logger.error("Exception reading Notion page content: %s", exc)
        return ""
