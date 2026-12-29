CREATE TABLE IF NOT EXISTS project_resource_allocations (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  allocation_percent INTEGER NOT NULL CHECK (allocation_percent BETWEEN 1 AND 100),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  notes VARCHAR(500),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_resource_allocation_dates CHECK (end_date >= start_date)
);
CREATE INDEX IF NOT EXISTS idx_resource_allocations_project_dates
  ON project_resource_allocations(project_id, start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_resource_allocations_user_dates
  ON project_resource_allocations(user_id, start_date, end_date);

CREATE TABLE IF NOT EXISTS project_risks (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  title VARCHAR(160) NOT NULL,
  description VARCHAR(2000),
  category VARCHAR(80) NOT NULL,
  likelihood INTEGER NOT NULL CHECK (likelihood BETWEEN 1 AND 5),
  impact INTEGER NOT NULL CHECK (impact BETWEEN 1 AND 5),
  mitigation_plan VARCHAR(2000),
  owner_id VARCHAR(20) REFERENCES users(id) ON DELETE SET NULL,
  target_date DATE,
  status VARCHAR(20) NOT NULL DEFAULT 'OPEN'
    CHECK (status IN ('OPEN', 'MITIGATING', 'RESOLVED', 'CLOSED')),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_project_risks_project_status
  ON project_risks(project_id, status, updated_at DESC);
