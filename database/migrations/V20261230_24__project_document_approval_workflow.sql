CREATE TABLE IF NOT EXISTS project_document_approvals (
    id BIGSERIAL PRIMARY KEY,
    project_id VARCHAR(80) NOT NULL,
    document_id INTEGER NOT NULL REFERENCES project_documents(id) ON DELETE CASCADE,
    version_number INTEGER NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    submitted_by VARCHAR(120) NOT NULL,
    submitted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reviewed_by VARCHAR(120),
    reviewed_at TIMESTAMP,
    remarks VARCHAR(2000),
    CONSTRAINT chk_document_approval_review_state CHECK (
        (status = 'PENDING' AND reviewed_by IS NULL AND reviewed_at IS NULL)
        OR (status IN ('APPROVED', 'REJECTED') AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)
    )
);

CREATE INDEX IF NOT EXISTS idx_project_document_approvals_history
    ON project_document_approvals(project_id, document_id, submitted_at DESC);
CREATE INDEX IF NOT EXISTS idx_project_document_approvals_pending
    ON project_document_approvals(project_id, status) WHERE status = 'PENDING';
-- Enforce one outstanding request per document version even under concurrent submissions.
CREATE UNIQUE INDEX IF NOT EXISTS uq_project_document_approval_pending
    ON project_document_approvals(project_id, document_id) WHERE status = 'PENDING';
