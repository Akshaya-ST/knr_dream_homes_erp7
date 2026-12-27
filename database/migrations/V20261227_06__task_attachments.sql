-- Secure task attachment metadata; binary files are stored under the configured upload root.
CREATE TABLE IF NOT EXISTS task_attachments (
  id SERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  file_name VARCHAR(255) NOT NULL,
  storage_key VARCHAR(80) NOT NULL,
  uploaded_by VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  uploaded_by_name VARCHAR(120) NOT NULL,
  uploaded_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_task_attachment_storage UNIQUE (storage_key)
);

CREATE INDEX IF NOT EXISTS idx_task_attachments_task_uploaded
  ON task_attachments(task_id, uploaded_at DESC);
