-- Normalize integration rows for MCP loader + tool registry (endpoint + capabilities).

UPDATE infinity_guardian.integrations
SET
  type = 'mcp_server',
  config = jsonb_build_object(
    'endpoint', COALESCE(config->>'endpoint', 'https://api.infinitycmd.com/v1'),
    'capabilities', jsonb_build_array('sensor_read', 'alarm_query', 'setpoint_write'),
    'provider', 'infinitycmd'
  )
WHERE name = 'InfinityCMD';

UPDATE infinity_guardian.integrations
SET
  type = 'mcp_server',
  config = jsonb_build_object(
    'endpoint', COALESCE(config->>'endpoint', 'https://api.infinityaware.com/v1'),
    'capabilities', jsonb_build_array('environment_monitoring', 'sensor_read'),
    'provider', 'infinityaware'
  )
WHERE name = 'InfinityAware';

UPDATE infinity_guardian.integrations
SET
  type = 'mcp_server',
  config = jsonb_build_object(
    'endpoint', COALESCE(config->>'endpoint', 'https://api.notion.com'),
    'capabilities', jsonb_build_array('page_read', 'page_write', 'database_query'),
    'provider', 'notion',
    'workspace_id', config->>'workspace_id'
  )
WHERE name = 'Notion MCP';

UPDATE infinity_guardian.integrations
SET
  type = 'external_api',
  config = jsonb_build_object(
    'endpoint', 'https://cloudkms.googleapis.com',
    'capabilities', jsonb_build_array('sign', 'verify'),
    'provider', 'gcp_kms',
    'key_ring', config->>'key_ring',
    'key_name', config->>'key_name'
  )
WHERE name = 'Cloud KMS';

UPDATE infinity_guardian.integrations
SET
  type = 'data_source',
  config = jsonb_build_object(
    'endpoint', 'https://wrzugelctfdnimgnfdln.supabase.co',
    'capabilities', jsonb_build_array('query', 'rpc'),
    'provider', 'supabase',
    'project_ref', config->>'project_ref'
  )
WHERE name = 'Supabase';
