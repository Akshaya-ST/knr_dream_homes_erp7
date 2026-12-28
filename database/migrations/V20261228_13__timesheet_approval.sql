-- Employee timesheet approval workflow
CREATE TABLE IF NOT EXISTS employee_timesheets (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  employee_name VARCHAR(120) NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'SUBMITTED'
    CHECK (status IN ('SUBMITTED','APPROVED','REJECTED')),
  submitted_at TIMESTAMP NOT NULL DEFAULT NOW(),
  reviewed_by VARCHAR(20) REFERENCES users(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMP,
  remarks VARCHAR(2000),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_timesheet_period CHECK (period_end >= period_start),
  CONSTRAINT uq_timesheet_period UNIQUE(project_id,user_id,period_start,period_end)
);
CREATE INDEX IF NOT EXISTS idx_employee_timesheets_project_status
  ON employee_timesheets(project_id,status,submitted_at);
CREATE INDEX IF NOT EXISTS idx_employee_timesheets_user
  ON employee_timesheets(user_id,submitted_at DESC);
