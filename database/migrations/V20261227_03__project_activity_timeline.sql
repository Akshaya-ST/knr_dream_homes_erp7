-- Project-wise audit/activity timeline.
CREATE TABLE IF NOT EXISTS project_activities (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  actor_id VARCHAR(20) REFERENCES users(id) ON DELETE SET NULL,
  actor_name VARCHAR(120) NOT NULL,
  actor_role VARCHAR(40),
  event_type VARCHAR(50) NOT NULL,
  title VARCHAR(160) NOT NULL,
  detail VARCHAR(1000),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_project_activities_project_created
  ON project_activities(project_id, created_at DESC);
