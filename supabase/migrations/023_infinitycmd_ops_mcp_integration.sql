-- InfinityCMD Ops MCP integration row (Phase C) — separate from UIHub Incident MCP.

INSERT INTO infinity_guardian.integrations (name, type, config, health_status, created_at, updated_at)
SELECT
  'InfinityCMD Ops MCP',
  'mcp_server',
  jsonb_build_object(
    'endpoint',
    'https://mcp-server.infinitycmd.com',
    'capabilities',
    jsonb_build_array(
      'create_incident',
      'create_task',
      'create_work_order',
      'list_incidents',
      'list_alerts'
    ),
    'provider',
    'infinitycmd_mcp',
    'live_incidents',
    true,
    'auth_mode',
    'legacy_and_dual'
  ),
  'unknown',
  NOW(),
  NOW()
WHERE NOT EXISTS (
  SELECT 1 FROM infinity_guardian.integrations WHERE name = 'InfinityCMD Ops MCP'
);
