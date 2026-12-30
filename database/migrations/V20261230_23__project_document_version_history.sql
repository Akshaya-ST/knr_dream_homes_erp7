ALTER TABLE project_documents
  ADD COLUMN IF NOT EXISTS document_group_id VARCHAR(64),
  ADD COLUMN IF NOT EXISTS version_number INTEGER NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS current_version BOOLEAN NOT NULL DEFAULT TRUE;

UPDATE project_documents
SET document_group_id = 'legacy-' || id::text
WHERE document_group_id IS NULL;

ALTER TABLE project_documents
  ALTER COLUMN document_group_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_project_documents_version_group
  ON project_documents(project_id, document_group_id, version_number DESC);
CREATE INDEX IF NOT EXISTS idx_project_documents_current
  ON project_documents(project_id, current_version);
