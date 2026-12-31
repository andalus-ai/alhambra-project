-- M44: initial relational schema for the optional Project Schedule adapter.
-- The host migration runner owns execution and transaction boundaries.
-- SQLite foreign-key enforcement must be enabled by the host connection.

CREATE TABLE IF NOT EXISTS alhambra_project_schedule (
  tenant_id TEXT NOT NULL CHECK (length(trim(tenant_id)) > 0),
  workspace_id TEXT NOT NULL CHECK (length(trim(workspace_id)) > 0),
  project_id TEXT NOT NULL CHECK (length(trim(project_id)) > 0),
  schedule_id TEXT NOT NULL CHECK (length(trim(schedule_id)) > 0),
  revision INTEGER NOT NULL CHECK (revision >= 0),
  payload_version INTEGER NOT NULL CHECK (payload_version > 0),
  payload_json TEXT NOT NULL CHECK (json_valid(payload_json)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  PRIMARY KEY (tenant_id, workspace_id, project_id, schedule_id)
);

CREATE INDEX IF NOT EXISTS idx_alhambra_project_schedule_project
  ON alhambra_project_schedule
    (tenant_id, workspace_id, project_id, schedule_id);

CREATE TABLE IF NOT EXISTS alhambra_project_schedule_idempotency (
  tenant_id TEXT NOT NULL CHECK (length(trim(tenant_id)) > 0),
  workspace_id TEXT NOT NULL CHECK (length(trim(workspace_id)) > 0),
  principal_id TEXT NOT NULL CHECK (length(trim(principal_id)) > 0),
  idempotency_key TEXT NOT NULL CHECK (length(trim(idempotency_key)) > 0),
  command_fingerprint TEXT NOT NULL CHECK (length(command_fingerprint) > 0),
  outcome_version INTEGER NOT NULL CHECK (outcome_version > 0),
  outcome_json TEXT NOT NULL CHECK (json_valid(outcome_json)),
  created_at TEXT NOT NULL,
  expires_at TEXT,
  PRIMARY KEY (tenant_id, workspace_id, principal_id, idempotency_key)
);

CREATE TABLE IF NOT EXISTS alhambra_project_schedule_audit (
  audit_id TEXT NOT NULL PRIMARY KEY,
  tenant_id TEXT NOT NULL,
  workspace_id TEXT NOT NULL,
  project_id TEXT NOT NULL,
  schedule_id TEXT NOT NULL,
  principal_id TEXT NOT NULL,
  action TEXT NOT NULL,
  revision_before INTEGER,
  revision_after INTEGER NOT NULL,
  occurred_at TEXT NOT NULL,
  payload_json TEXT NOT NULL CHECK (json_valid(payload_json))
);

CREATE INDEX IF NOT EXISTS idx_alhambra_project_schedule_audit_scope
  ON alhambra_project_schedule_audit
    (tenant_id, workspace_id, project_id, schedule_id, occurred_at);

CREATE TABLE IF NOT EXISTS alhambra_project_schedule_outbox (
  outbox_id TEXT NOT NULL PRIMARY KEY,
  tenant_id TEXT NOT NULL,
  workspace_id TEXT NOT NULL,
  project_id TEXT NOT NULL,
  schedule_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  event_version INTEGER NOT NULL CHECK (event_version > 0),
  payload_json TEXT NOT NULL CHECK (json_valid(payload_json)),
  occurred_at TEXT NOT NULL,
  available_at TEXT NOT NULL,
  published_at TEXT,
  attempts INTEGER NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  last_error_code TEXT
);

CREATE INDEX IF NOT EXISTS idx_alhambra_project_schedule_outbox_pending
  ON alhambra_project_schedule_outbox (available_at, occurred_at)
  WHERE published_at IS NULL;
