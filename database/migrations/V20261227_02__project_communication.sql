-- Project communication messages.
-- Secure project documents use the existing project_documents.file_url column
-- as an opaque storage key; physical files are stored under KNR_UPLOAD_DIR.

CREATE TABLE IF NOT EXISTS project_messages (
  id SERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  sender_id VARCHAR(20) NOT NULL REFERENCES users(id),
  sender_name VARCHAR(120) NOT NULL,
  sender_role VARCHAR(40) NOT NULL,
  message VARCHAR(4000) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_project_messages_project_created
  ON project_messages(project_id, created_at ASC);
