-- Point Incident MCP at UIHub live API (Phase B) for ADK mcp_runtime POST ticket_create.

UPDATE infinity_guardian.integrations
SET
  type = 'mcp_server',
  config = jsonb_build_object(
    'endpoint',
    COALESCE(
      NULLIF(config->>'endpoint', 'mcp://incident.infinityguardian/synthetic'),
      'https://dev-api.fminfinityuihub.com'
    ),
    'capabilities',
    jsonb_build_array(
      'ticket_create',
      'ticket_update',
      'search_incidents',
      'get_incident'
    ),
    'provider',
    'uihub',
    'live_incidents',
    true
  ),
  health_status = 'healthy',
  updated_at = NOW()
WHERE name = 'Incident MCP';
