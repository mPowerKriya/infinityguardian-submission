"""
MCP Toolset loader — fetches the integration registry from the Next.js app
and constructs MCPToolset connections.

Maps to lib/agent-engine/tool-registry.ts. The registry is served by
GET {AGENT_MCP_REGISTRY_URL}/api/internal/integrations (Bearer AGENT_RUNTIME_API_KEY).

Each entry has this shape (see app/api/admin/integrations/route.ts):
  { id, name, type, enabled, health_status,
    config: { endpoint, capabilities: [...], provider } }

The 6 servers currently in the registry:
  SCADA MCP          → sensor_read, alarm_query, setpoint_write
  BMS MCP            → hvac_control, environment_monitoring, access_control
  Observability MCP  → metrics_query, log_search, trace_analysis
  ITSM MCP           → ticket_create, ticket_update, runbook_execute
  Notion MCP         → page_read, page_write, database_query
  Slack MCP          → message_send, channel_create, user_notify
"""

from __future__ import annotations

import logging
import os
from dataclasses import dataclass, field
from typing import Any

import httpx

logger = logging.getLogger("agents.tools.mcp_loader")


@dataclass
class MCPServerInfo:
    """Parsed MCP server metadata from the integration registry."""

    id: str
    name: str
    endpoint: str
    capabilities: list[str]
    provider: str
    enabled: bool = True
    health_status: str = "healthy"


@dataclass
class LoadedMCPRegistry:
    """Result of loading the MCP integration registry."""

    servers: list[MCPServerInfo] = field(default_factory=list)
    capability_index: dict[str, int] = field(default_factory=dict)

    def server_for_capability(self, capability: str) -> MCPServerInfo | None:
        """Look up which server provides a given capability."""
        idx = self.capability_index.get(capability)
        if idx is not None and idx < len(self.servers):
            return self.servers[idx]
        return None

    def capabilities_for_server(self, server_name: str) -> list[str]:
        """Get all capabilities provided by a named server."""
        for server in self.servers:
            if server.name == server_name:
                return server.capabilities
        return []


# 11.C lite — per-domain MCP capability subsets (commander / war room mode)
DOMAIN_CAPABILITY_SUBSETS: dict[str, list[str]] = {
    "network": ["metrics_query", "trace_analysis", "alarm_query"],
    "app": ["log_search"],
    "infra": ["environment_monitoring"],
}


def capabilities_for_domain(domain: str) -> list[str]:
    """Logical tool subset for an investigator domain."""
    return DOMAIN_CAPABILITY_SUBSETS.get(domain, ["metrics_query"])


def tools_for_domain(registry: LoadedMCPRegistry, domain: str) -> list[MCPServerInfo]:
    """Registry servers that expose any capability in the domain subset."""
    wanted = set(capabilities_for_domain(domain))
    matched: list[MCPServerInfo] = []
    seen: set[str] = set()
    for cap in wanted:
        server = registry.server_for_capability(cap)
        if server and server.id not in seen:
            matched.append(server)
            seen.add(server.id)
    return matched


async def load_mcp_tools(registry_url: str) -> LoadedMCPRegistry:
    """
    Fetch the MCP integration registry and build a capability index.

    Args:
        registry_url: Base URL of the Next.js app (e.g. http://localhost:3000).

    Returns:
        LoadedMCPRegistry with servers and capability → server index mapping.
    """
    registry = LoadedMCPRegistry()

    try:
        api_key = os.environ.get("AGENT_RUNTIME_API_KEY", "")
        headers: dict[str, str] = {}
        if api_key:
            headers["Authorization"] = f"Bearer {api_key}"

        async with httpx.AsyncClient(timeout=10.0) as client:
            url = f"{registry_url.rstrip('/')}/api/internal/integrations"
            response = await client.get(url, headers=headers)
            response.raise_for_status()

            data = response.json()
            integrations: list[dict[str, Any]] = data.get("integrations", [])

            for integration in integrations:
                # Filter to enabled + healthy entries
                if not integration.get("enabled", False):
                    continue
                if integration.get("health_status") != "healthy":
                    continue

                config = integration.get("config", {})
                endpoint = config.get("endpoint", "")
                capabilities = config.get("capabilities", [])
                provider = config.get("provider", "unknown")

                server = MCPServerInfo(
                    id=integration.get("id", ""),
                    name=integration.get("name", ""),
                    endpoint=endpoint,
                    capabilities=capabilities,
                    provider=provider,
                    enabled=True,
                    health_status="healthy",
                )

                server_idx = len(registry.servers)
                registry.servers.append(server)

                # Build capability → server index
                for cap in capabilities:
                    registry.capability_index[cap] = server_idx

            logger.info(
                "Loaded %d MCP servers with %d capabilities",
                len(registry.servers),
                len(registry.capability_index),
            )

    except httpx.HTTPError as exc:
        logger.warning("Failed to fetch MCP registry from %s: %s", registry_url, exc)
    except Exception as exc:
        logger.error("Unexpected error loading MCP registry: %s", exc)

    return registry
