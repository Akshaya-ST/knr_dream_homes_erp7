-- Task-specific discussion thread. Comments are append-only through the application API.
CREATE TABLE IF NOT EXISTS task_comments (
  id SERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  author_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  author_name VARCHAR(120) NOT NULL,
  author_role VARCHAR(40) NOT NULL,
  message VARCHAR(4000) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_task_comments_task_created
  ON task_comments(task_id, created_at ASC);
