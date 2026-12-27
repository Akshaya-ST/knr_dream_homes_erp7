-- Link tasks to canonical projects without guessing the project for historical rows.
ALTER TABLE tasks
  ADD COLUMN IF NOT EXISTS project_id VARCHAR(20);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM information_schema.table_constraints
    WHERE constraint_name = 'fk_tasks_project'
      AND table_name = 'tasks'
  ) THEN
    ALTER TABLE tasks
      ADD CONSTRAINT fk_tasks_project
      FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_tasks_project_due
  ON tasks(project_id, due_date ASC);
