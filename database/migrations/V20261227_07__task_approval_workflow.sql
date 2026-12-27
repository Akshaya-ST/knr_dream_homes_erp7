ALTER TABLE tasks
  ADD COLUMN IF NOT EXISTS approval_status VARCHAR(30) NOT NULL DEFAULT 'NOT_SUBMITTED',
  ADD COLUMN IF NOT EXISTS submitted_at TIMESTAMP,
  ADD COLUMN IF NOT EXISTS reviewed_by VARCHAR(20),
  ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMP,
  ADD COLUMN IF NOT EXISTS review_remarks VARCHAR(2000);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE constraint_name = 'fk_tasks_reviewed_by'
      AND table_name = 'tasks'
  ) THEN
    ALTER TABLE tasks
      ADD CONSTRAINT fk_tasks_reviewed_by
      FOREIGN KEY (reviewed_by) REFERENCES users(id) ON DELETE SET NULL;
  END IF;
END $$;

UPDATE tasks
SET approval_status = CASE WHEN done = TRUE THEN 'APPROVED' ELSE 'NOT_SUBMITTED' END
WHERE approval_status IS NULL OR approval_status = '';

CREATE INDEX IF NOT EXISTS idx_tasks_approval_status
  ON tasks(approval_status, submitted_at DESC);
