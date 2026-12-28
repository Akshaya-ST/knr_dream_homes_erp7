-- Employee task time tracking and daily worklogs.
CREATE TABLE IF NOT EXISTS task_worklogs (
  id SERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  employee_name VARCHAR(120) NOT NULL,
  task_title VARCHAR(200) NOT NULL,
  work_date DATE NOT NULL,
  hours NUMERIC(6,2) NOT NULL,
  description VARCHAR(1000),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_task_worklogs_hours CHECK (hours > 0 AND hours <= 24)
);

CREATE INDEX IF NOT EXISTS idx_task_worklogs_task_date
  ON task_worklogs(task_id, work_date DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_task_worklogs_user_date
  ON task_worklogs(user_id, work_date DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_task_worklogs_project_date
  ON task_worklogs(project_id, work_date DESC, created_at DESC);
