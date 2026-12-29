-- Employee learning, procurement, vendor, site operations and finance analytics
CREATE TABLE IF NOT EXISTS training_courses (
  id BIGSERIAL PRIMARY KEY,
  title VARCHAR(160) NOT NULL,
  description VARCHAR(2000),
  provider VARCHAR(160),
  duration_hours NUMERIC(7,2) NOT NULL DEFAULT 0 CHECK (duration_hours >= 0),
  mandatory BOOLEAN NOT NULL DEFAULT FALSE,
  active BOOLEAN NOT NULL DEFAULT TRUE,
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS employee_training_records (
  id BIGSERIAL PRIMARY KEY,
  course_id BIGINT NOT NULL REFERENCES training_courses(id),
  user_id VARCHAR(20) NOT NULL REFERENCES users(id),
  assigned_by VARCHAR(20) NOT NULL REFERENCES users(id),
  due_date DATE,
  status VARCHAR(20) NOT NULL DEFAULT 'ASSIGNED'
    CHECK (status IN ('ASSIGNED','IN_PROGRESS','COMPLETED','WAIVED')),
  completed_at TIMESTAMP,
  remarks VARCHAR(500),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  UNIQUE(course_id,user_id)
);
CREATE INDEX IF NOT EXISTS idx_training_user_status ON employee_training_records(user_id,status);

CREATE TABLE IF NOT EXISTS vendors (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(160) NOT NULL,
  contact_person VARCHAR(120),
  phone VARCHAR(30),
  email VARCHAR(160),
  address VARCHAR(500),
  tax_reference VARCHAR(40),
  category VARCHAR(80),
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','INACTIVE','BLOCKED')),
  notes VARCHAR(1000),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_vendors_email ON vendors(LOWER(email)) WHERE email IS NOT NULL AND email <> '';

CREATE TABLE IF NOT EXISTS purchase_requests (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id),
  vendor_id BIGINT REFERENCES vendors(id),
  requested_by VARCHAR(20) NOT NULL REFERENCES users(id),
  item_name VARCHAR(160) NOT NULL,
  quantity NUMERIC(14,3) NOT NULL CHECK (quantity > 0),
  unit VARCHAR(30) NOT NULL,
  estimated_unit_cost NUMERIC(14,2) NOT NULL CHECK (estimated_unit_cost >= 0),
  estimated_total NUMERIC(16,2) NOT NULL CHECK (estimated_total >= 0),
  needed_by DATE,
  justification VARCHAR(1000),
  status VARCHAR(20) NOT NULL DEFAULT 'SUBMITTED'
    CHECK (status IN ('SUBMITTED','APPROVED','REJECTED','ORDERED','RECEIVED','CANCELLED')),
  reviewed_by VARCHAR(20) REFERENCES users(id),
  reviewed_at TIMESTAMP,
  review_remarks VARCHAR(500),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_purchase_requests_project_status ON purchase_requests(project_id,status,created_at DESC);

CREATE TABLE IF NOT EXISTS material_consumptions (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id),
  material_name VARCHAR(120) NOT NULL,
  quantity NUMERIC(14,3) NOT NULL CHECK (quantity > 0),
  unit VARCHAR(30) NOT NULL,
  unit_cost NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (unit_cost >= 0),
  stage_number INTEGER,
  consumed_on DATE NOT NULL DEFAULT CURRENT_DATE,
  recorded_by VARCHAR(20) NOT NULL REFERENCES users(id),
  remarks VARCHAR(500),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_material_consumption_project_date ON material_consumptions(project_id,consumed_on DESC);

CREATE TABLE IF NOT EXISTS equipment_assets (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  asset_name VARCHAR(160) NOT NULL,
  asset_code VARCHAR(60) UNIQUE,
  category VARCHAR(80),
  serial_number VARCHAR(100),
  location VARCHAR(160),
  condition_status VARCHAR(20) NOT NULL DEFAULT 'GOOD'
    CHECK (condition_status IN ('NEW','GOOD','FAIR','POOR','OUT_OF_SERVICE')),
  acquired_on DATE,
  next_maintenance_on DATE,
  notes VARCHAR(500),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS equipment_maintenance (
  id BIGSERIAL PRIMARY KEY,
  equipment_id BIGINT NOT NULL REFERENCES equipment_assets(id) ON DELETE CASCADE,
  maintenance_date DATE NOT NULL DEFAULT CURRENT_DATE,
  maintenance_type VARCHAR(80) NOT NULL,
  cost NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (cost >= 0),
  performed_by VARCHAR(120),
  next_due_date DATE,
  remarks VARCHAR(500),
  recorded_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS site_inspections (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id),
  title VARCHAR(160) NOT NULL,
  inspection_type VARCHAR(80) NOT NULL,
  scheduled_on DATE NOT NULL,
  inspector_id VARCHAR(20) REFERENCES users(id),
  status VARCHAR(20) NOT NULL DEFAULT 'SCHEDULED'
    CHECK (status IN ('SCHEDULED','IN_PROGRESS','PASSED','FAILED','FOLLOW_UP')),
  findings VARCHAR(2000),
  corrective_action VARCHAR(1000),
  completed_at TIMESTAMP,
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_site_inspections_project_date ON site_inspections(project_id,scheduled_on DESC);

CREATE TABLE IF NOT EXISTS supplier_invoices (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  vendor_id BIGINT REFERENCES vendors(id),
  invoice_number VARCHAR(80) NOT NULL,
  invoice_date DATE NOT NULL,
  due_date DATE,
  amount NUMERIC(16,2) NOT NULL CHECK (amount > 0),
  paid_amount NUMERIC(16,2) NOT NULL DEFAULT 0 CHECK (paid_amount >= 0 AND paid_amount <= amount),
  status VARCHAR(20) NOT NULL DEFAULT 'UNPAID'
    CHECK (status IN ('UNPAID','PART_PAID','PAID','OVERDUE','CANCELLED')),
  notes VARCHAR(500),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  UNIQUE(vendor_id,invoice_number)
);
CREATE INDEX IF NOT EXISTS idx_supplier_invoices_due ON supplier_invoices(due_date,status);
