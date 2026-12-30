CREATE TABLE IF NOT EXISTS contractors (
  id BIGSERIAL PRIMARY KEY,
  company_name VARCHAR(160) NOT NULL,
  contact_person VARCHAR(120),
  phone VARCHAR(30),
  email VARCHAR(160),
  trade VARCHAR(100),
  address VARCHAR(500),
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
    CHECK (status IN ('ACTIVE','INACTIVE','BLOCKED')),
  created_by VARCHAR(20) REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_contractors_status_name
  ON contractors(status, company_name);

CREATE TABLE IF NOT EXISTS project_contractor_assignments (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(40) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  contractor_id BIGINT NOT NULL REFERENCES contractors(id) ON DELETE RESTRICT,
  work_scope VARCHAR(500) NOT NULL,
  contract_reference VARCHAR(100),
  agreed_amount NUMERIC(16,2) NOT NULL DEFAULT 0 CHECK (agreed_amount >= 0),
  start_date DATE,
  end_date DATE,
  status VARCHAR(20) NOT NULL DEFAULT 'PLANNED'
    CHECK (status IN ('PLANNED','ACTIVE','COMPLETED','ON_HOLD','CANCELLED')),
  notes VARCHAR(500),
  assigned_by VARCHAR(20) REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CHECK (end_date IS NULL OR start_date IS NULL OR end_date >= start_date)
);
CREATE INDEX IF NOT EXISTS idx_project_contractors_project
  ON project_contractor_assignments(project_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_project_contractors_contractor
  ON project_contractor_assignments(contractor_id);
