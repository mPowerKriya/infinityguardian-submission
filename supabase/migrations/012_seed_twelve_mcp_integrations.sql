-- Seed 12 logical MCP integrations (Phase A synthetic endpoints).
-- Table: infinity_guardian.integrations — no tenant_id (name is UNIQUE globally).

INSERT INTO infinity_guardian.integrations (name, type, enabled, health_status, config)
SELECT v.name, 'mcp_server', true, 'healthy', v.config::jsonb
FROM (
  VALUES
    ('Telemetry MCP', '{"endpoint":"mcp://telemetry.infinityguardian/synthetic","capabilities":["sensor_read","metrics_query"],"provider":"synthetic"}'),
    ('Incident MCP', '{"endpoint":"mcp://incident.infinityguardian/synthetic","capabilities":["ticket_create","ticket_update"],"provider":"synthetic"}'),
    ('Compliance MCP', '{"endpoint":"mcp://compliance.infinityguardian/synthetic","capabilities":["page_read","database_query"],"provider":"synthetic"}'),
    ('Control MCP', '{"endpoint":"mcp://control.infinityguardian/synthetic","capabilities":["setpoint_write","hvac_control"],"provider":"synthetic"}'),
    ('Occupancy MCP', '{"endpoint":"mcp://occupancy.infinityguardian/synthetic","capabilities":["environment_monitoring"],"provider":"synthetic"}'),
    ('Mass Notification MCP', '{"endpoint":"mcp://notify.infinityguardian/synthetic","capabilities":["message_send","user_notify"],"provider":"synthetic"}'),
    ('Egress Access MCP', '{"endpoint":"mcp://egress.infinityguardian/synthetic","capabilities":["access_control"],"provider":"synthetic"}'),
    ('App Logs MCP', '{"endpoint":"mcp://applogs.infinityguardian/synthetic","capabilities":["log_search"],"provider":"synthetic"}'),
    ('Network Telemetry MCP', '{"endpoint":"mcp://nettelemetry.infinityguardian/synthetic","capabilities":["trace_analysis","alarm_query"],"provider":"synthetic"}'),
    ('Threat Feed MCP', '{"endpoint":"mcp://threat.infinityguardian/synthetic","capabilities":["sensor_read"],"provider":"synthetic"}'),
    ('Notion Bridge MCP', '{"endpoint":"https://api.notion.com","capabilities":["page_read","page_write","database_query"],"provider":"notion"}'),
    ('Slack Bridge MCP', '{"endpoint":"mcp://slack.infinityguardian/synthetic","capabilities":["message_send","channel_create"],"provider":"synthetic"}')
) AS v(name, config)
WHERE NOT EXISTS (
  SELECT 1 FROM infinity_guardian.integrations i WHERE i.name = v.name
);
