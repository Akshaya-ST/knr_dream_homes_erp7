ALTER TABLE tasks
  ADD COLUMN IF NOT EXISTS progress_percent INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS progress_updated_at TIMESTAMP;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE constraint_name = 'chk_tasks_progress_percent'
      AND table_name = 'tasks'
  ) THEN
    ALTER TABLE tasks
      ADD CONSTRAINT chk_tasks_progress_percent
      CHECK (progress_percent >= 0 AND progress_percent <= 100);
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS task_progress_updates (
  id SERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  author_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  progress_percent INTEGER NOT NULL CHECK (progress_percent >= 0 AND progress_percent <= 99),
  note VARCHAR(500),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_task_progress_task_created
  ON task_progress_updates(task_id, created_at DESC);
