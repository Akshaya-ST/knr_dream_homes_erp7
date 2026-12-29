-- =====================================================================
-- KNR DREAM HOMES ERP - Database: knr_erp_db
-- Complete Schema (Users/RBAC, Projects, 30 Stages, Materials,
-- Labour, Finance/Cost, Quality/Safety, Snags, Handover, Approvals,
-- Notifications, Tasks, Audit)
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. USERS & RBAC ------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
  id VARCHAR(20) PRIMARY KEY,
  employee_code VARCHAR(30) UNIQUE NOT NULL,
  full_name VARCHAR(120) NOT NULL,
  email VARCHAR(120) UNIQUE NOT NULL,
  mobile VARCHAR(20),
  department VARCHAR(80),
  designation VARCHAR(80) NOT NULL,
  username VARCHAR(60) UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  role VARCHAR(40) NOT NULL,
  active BOOLEAN DEFAULT TRUE,
  mfa_enabled BOOLEAN DEFAULT TRUE,
  otp_verified_at TIMESTAMP,
  approval_value_limit BIGINT DEFAULT 0,
  assigned_project_ids TEXT[] DEFAULT '{}',
  created_by VARCHAR(20),
  approved_by VARCHAR(20),
  created_at TIMESTAMP DEFAULT NOW(),
  date_of_birth DATE,
  home_address TEXT,
  emergency_contact_number VARCHAR(20),
  emergency_contact_address TEXT,
  social_media_links TEXT,
  profile_image_url TEXT
);

CREATE TABLE IF NOT EXISTS otp_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id VARCHAR(20) REFERENCES users(id) ON DELETE CASCADE,
  otp_hash TEXT NOT NULL,
  expires_at TIMESTAMP NOT NULL,
  used BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);

-- 2. PROJECTS & 30-STAGE WORKFLOW --------------------------------------
CREATE TABLE IF NOT EXISTS projects (
  id VARCHAR(20) PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  client VARCHAR(120),
  client_mobile VARCHAR(20),
  client_email VARCHAR(120),
  manager VARCHAR(120),
  site_engineer VARCHAR(120),
  architect VARCHAR(120),
  structural_engineer VARCHAR(120),
  project_type VARCHAR(40),
  site_address TEXT,
  city VARCHAR(80),
  land_area_sqft NUMERIC(10,2) DEFAULT 0,
  built_up_area_sqft NUMERIC(10,2) DEFAULT 0,
  floors INT DEFAULT 0,
  bedrooms INT DEFAULT 0,
  bathrooms INT DEFAULT 0,
  contract_value BIGINT DEFAULT 0,
  revised_contract_value BIGINT DEFAULT 0,
  permit_number VARCHAR(80),
  agreement_number VARCHAR(80),
  soil_report_status VARCHAR(40),
  start_date DATE,
  target_date DATE,
  completed_on DATE,
  status VARCHAR(30) DEFAULT 'PLANNING',
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS project_assignments (
  project_id VARCHAR(20) REFERENCES projects(id) ON DELETE CASCADE,
  user_id VARCHAR(20) REFERENCES users(id) ON DELETE CASCADE,
  assigned_by VARCHAR(20),
  assigned_at TIMESTAMP DEFAULT NOW(),
  PRIMARY KEY (project_id, user_id)
);

CREATE TABLE IF NOT EXISTS project_stages (
  id SERIAL PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id) ON DELETE CASCADE,
  stage_number INT NOT NULL,
  activity_id VARCHAR(20) NOT NULL,
  name VARCHAR(200) NOT NULL,
  wbs_group VARCHAR(40) NOT NULL,
  assigned_to VARCHAR(120),
  department VARCHAR(80),
  planned_start DATE,
  planned_finish DATE,
  actual_start DATE,
  actual_finish DATE,
  planned_qty NUMERIC(10,2) DEFAULT 0,
  completed_qty NUMERIC(10,2) DEFAULT 0,
  progress INT DEFAULT 0,
  material_requirement TEXT,
  labour_requirement TEXT,
  estimated_cost BIGINT DEFAULT 0,
  actual_cost BIGINT DEFAULT 0,
  inspection_status VARCHAR(20) DEFAULT 'pending',
  approval_status VARCHAR(20) DEFAULT 'pending',
  remarks TEXT,
  inspection_remarks TEXT,
  photos TEXT[] DEFAULT '{}',
  documents TEXT[] DEFAULT '{}',
  UNIQUE (project_id, stage_number)
);

CREATE TABLE IF NOT EXISTS project_documents (
  id SERIAL PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id) ON DELETE CASCADE,
  category VARCHAR(120) NOT NULL,
  file_name VARCHAR(255) NOT NULL,
  file_url TEXT,
  stage_tag VARCHAR(80),
  uploaded_by VARCHAR(20),
  uploaded_at TIMESTAMP DEFAULT NOW()
);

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

CREATE TABLE IF NOT EXISTS project_activities (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  actor_id VARCHAR(20) REFERENCES users(id) ON DELETE SET NULL,
  actor_name VARCHAR(120) NOT NULL,
  actor_role VARCHAR(40),
  event_type VARCHAR(50) NOT NULL,
  title VARCHAR(160) NOT NULL,
  detail VARCHAR(1000),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_project_activities_project_created
  ON project_activities(project_id, created_at DESC);

-- 3. MATERIALS, PROCUREMENT & LABOUR -----------------------------------
CREATE TABLE IF NOT EXISTS material_plans (
  id SERIAL PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id) ON DELETE CASCADE,
  material VARCHAR(80) NOT NULL,
  unit VARCHAR(20) NOT NULL,
  planned_qty NUMERIC(12,2) DEFAULT 0,
  issued_qty NUMERIC(12,2) DEFAULT 0,
  actual_qty NUMERIC(12,2) DEFAULT 0,
  wastage_qty NUMERIC(12,2) DEFAULT 0,
  return_qty NUMERIC(12,2) DEFAULT 0,
  estimated_rate NUMERIC(12,2) DEFAULT 0,
  actual_rate NUMERIC(12,2) DEFAULT 0
);

CREATE TABLE IF NOT EXISTS goods_receipt_notes (
  id VARCHAR(20) PRIMARY KEY,
  po_id VARCHAR(30),
  project_id VARCHAR(20) REFERENCES projects(id),
  vendor VARCHAR(120),
  material VARCHAR(80),
  received_qty NUMERIC(12,2),
  unit VARCHAR(20),
  received_date DATE DEFAULT CURRENT_DATE,
  challan_no VARCHAR(60),
  remarks TEXT
);

CREATE TABLE IF NOT EXISTS material_issues (
  id VARCHAR(20) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  stage_number INT,
  material VARCHAR(80),
  quantity NUMERIC(12,2),
  unit VARCHAR(20),
  issued_to VARCHAR(120),
  issue_date DATE DEFAULT CURRENT_DATE,
  remarks TEXT
);

CREATE TABLE IF NOT EXISTS labour_records (
  id VARCHAR(20) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  stage_number INT,
  trade VARCHAR(80),
  worker_count INT,
  contractor VARCHAR(120),
  work_date DATE DEFAULT CURRENT_DATE,
  hours NUMERIC(5,2) DEFAULT 8
);

-- 4. COST & FINANCE ----------------------------------------------------
CREATE TABLE IF NOT EXISTS project_cost_items (
  id SERIAL PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id) ON DELETE CASCADE,
  category VARCHAR(60) NOT NULL,
  estimated_cost BIGINT DEFAULT 0,
  actual_cost BIGINT DEFAULT 0,
  remarks TEXT
);

CREATE TABLE IF NOT EXISTS variation_costs (
  id VARCHAR(30) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  description TEXT,
  amount BIGINT,
  variation_date DATE DEFAULT CURRENT_DATE,
  approved BOOLEAN DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS project_financial_closure (
  project_id VARCHAR(20) PRIMARY KEY REFERENCES projects(id) ON DELETE CASCADE,
  original_contract_value BIGINT DEFAULT 0,
  revised_contract_value BIGINT DEFAULT 0,
  customer_receipts BIGINT DEFAULT 0,
  supplier_dues BIGINT DEFAULT 0,
  subcontractor_dues BIGINT DEFAULT 0
);

CREATE TABLE IF NOT EXISTS finance_transactions (
  id SERIAL PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  title VARCHAR(150),
  note TEXT,
  amount BIGINT,
  is_income BOOLEAN,
  txn_date DATE DEFAULT CURRENT_DATE,
  status VARCHAR(30) DEFAULT 'approved',
  created_by VARCHAR(20)
);

-- 5. QUALITY, SAFETY, SNAGS & HANDOVER ---------------------------------
CREATE TABLE IF NOT EXISTS cube_test_reports (
  id VARCHAR(20) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  stage_number INT,
  mix_grade VARCHAR(20),
  slump_mm NUMERIC(6,2),
  strength_7_day NUMERIC(6,2),
  strength_28_day NUMERIC(6,2),
  test_date DATE DEFAULT CURRENT_DATE,
  tested_by VARCHAR(120),
  remarks TEXT
);

CREATE TABLE IF NOT EXISTS material_test_certificates (
  id VARCHAR(20) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  material VARCHAR(100),
  batch_no VARCHAR(60),
  certificate_no VARCHAR(80),
  supplier VARCHAR(120),
  test_result VARCHAR(30),
  cert_date DATE DEFAULT CURRENT_DATE
);

CREATE TABLE IF NOT EXISTS leak_test_records (
  id VARCHAR(20) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  stage_number INT,
  area VARCHAR(120),
  method VARCHAR(120),
  passed BOOLEAN,
  tested_by VARCHAR(120),
  test_date DATE DEFAULT CURRENT_DATE,
  remarks TEXT
);

CREATE TABLE IF NOT EXISTS safety_incidents (
  id VARCHAR(20) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  stage_number INT,
  severity VARCHAR(30),
  description TEXT,
  corrective_action TEXT,
  incident_date DATE DEFAULT CURRENT_DATE,
  reported_by VARCHAR(120)
);

CREATE TABLE IF NOT EXISTS snag_items (
  id VARCHAR(20) PRIMARY KEY,
  project_id VARCHAR(20) REFERENCES projects(id),
  stage_number INT,
  location VARCHAR(150),
  description TEXT,
  severity VARCHAR(30),
  status VARCHAR(30) DEFAULT 'open',
  rectification_photo TEXT,
  closed_by VARCHAR(120),
  closed_on DATE
);

CREATE TABLE IF NOT EXISTS handover_checklists (
  project_id VARCHAR(20) PRIMARY KEY REFERENCES projects(id) ON DELETE CASCADE,
  final_inspection_done BOOLEAN DEFAULT FALSE,
  final_cleaning_done BOOLEAN DEFAULT FALSE,
  as_built_drawings_handed_over BOOLEAN DEFAULT FALSE,
  occupancy_certificate_provided BOOLEAN DEFAULT FALSE,
  warranties_and_manuals_handed_over BOOLEAN DEFAULT FALSE,
  key_handover_acknowledged BOOLEAN DEFAULT FALSE,
  customer_feedback_received BOOLEAN DEFAULT FALSE,
  closure_approved_by_md BOOLEAN DEFAULT FALSE,
  customer_feedback TEXT,
  md_remarks TEXT,
  closed_on TIMESTAMP
);

-- 6. HR ATTENDANCE & LEAVE ---------------------------------------------
CREATE TABLE IF NOT EXISTS attendance_records (
  id VARCHAR(40) PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  attendance_date DATE NOT NULL,
  status VARCHAR(20) NOT NULL CHECK (status IN ('PRESENT', 'ABSENT', 'HALF_DAY', 'ON_LEAVE')),
  check_in TIMESTAMP,
  check_out TIMESTAMP,
  remarks TEXT,
  marked_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uk_attendance_user_date UNIQUE (user_id, attendance_date),
  CONSTRAINT ck_attendance_time_order CHECK (check_out IS NULL OR check_in IS NULL OR check_out >= check_in)
);

CREATE TABLE IF NOT EXISTS leave_requests (
  id VARCHAR(40) PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  leave_type VARCHAR(40) NOT NULL CHECK (leave_type IN ('CASUAL', 'SICK', 'EARNED', 'UNPAID', 'OTHER')),
  from_date DATE NOT NULL,
  to_date DATE NOT NULL,
  reason TEXT NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
  reviewer_id VARCHAR(20) REFERENCES users(id),
  review_reason TEXT,
  applied_at TIMESTAMP NOT NULL DEFAULT NOW(),
  reviewed_at TIMESTAMP,
  CONSTRAINT ck_leave_date_order CHECK (to_date >= from_date)
);

CREATE INDEX IF NOT EXISTS idx_attendance_date ON attendance_records(attendance_date);
CREATE INDEX IF NOT EXISTS idx_attendance_user_date ON attendance_records(user_id, attendance_date DESC);
CREATE INDEX IF NOT EXISTS idx_leave_user_applied ON leave_requests(user_id, applied_at DESC);
CREATE INDEX IF NOT EXISTS idx_leave_status_applied ON leave_requests(status, applied_at DESC);

-- 7. APPROVALS, NOTIFICATIONS, TASKS & AUDIT ---------------------------
CREATE TABLE IF NOT EXISTS approval_requests (
  id VARCHAR(30) PRIMARY KEY,
  sender_id VARCHAR(20) REFERENCES users(id),
  sender_name VARCHAR(120),
  sender_role VARCHAR(80),
  title VARCHAR(200),
  message TEXT,
  amount BIGINT DEFAULT 0,
  attachments TEXT[] DEFAULT '{}',
  status VARCHAR(30) DEFAULT 'PENDING',
  response_reason TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  responded_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS notifications (
  id SERIAL PRIMARY KEY,
  user_role VARCHAR(40),
  user_id VARCHAR(20),
  title VARCHAR(150),
  body TEXT,
  time_label VARCHAR(40),
  kind VARCHAR(30),
  priority VARCHAR(20) DEFAULT 'normal',
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tasks (
  id SERIAL PRIMARY KEY,
  title VARCHAR(200),
  project VARCHAR(200),
  project_id VARCHAR(20),
  start_date DATE,
  due_date DATE,
  assigned_to VARCHAR(20),
  created_by VARCHAR(20),
  done BOOLEAN DEFAULT FALSE,
  approval_status VARCHAR(30) NOT NULL DEFAULT 'NOT_SUBMITTED',
  submitted_at TIMESTAMP,
  reviewed_by VARCHAR(20) REFERENCES users(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMP,
  review_remarks VARCHAR(2000),
  progress_percent INTEGER NOT NULL DEFAULT 0,
  progress_updated_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  CONSTRAINT chk_tasks_progress_percent CHECK (progress_percent >= 0 AND progress_percent <= 100),
  CONSTRAINT fk_tasks_project FOREIGN KEY (project_id)
    REFERENCES projects(id) ON DELETE SET NULL
);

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

CREATE TABLE IF NOT EXISTS task_comments (
  id SERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  author_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  author_name VARCHAR(120) NOT NULL,
  author_role VARCHAR(40) NOT NULL,
  message VARCHAR(4000) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_task_comments_task_created
  ON task_comments(task_id, created_at ASC);

CREATE TABLE IF NOT EXISTS task_attachments (
  id SERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  file_name VARCHAR(255) NOT NULL,
  storage_key VARCHAR(80) NOT NULL,
  uploaded_by VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  uploaded_by_name VARCHAR(120) NOT NULL,
  uploaded_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_task_attachment_storage UNIQUE (storage_key)
);

CREATE INDEX IF NOT EXISTS idx_task_attachments_task_uploaded
  ON task_attachments(task_id, uploaded_at DESC);

CREATE TABLE IF NOT EXISTS task_worklogs (
  id SERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  employee_name VARCHAR(120) NOT NULL,
  task_title VARCHAR(200) NOT NULL,
  work_date DATE NOT NULL,
  hours NUMERIC(6,2) NOT NULL CHECK (hours > 0 AND hours <= 24),
  description VARCHAR(1000),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_task_worklogs_task_date
  ON task_worklogs(task_id, work_date DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_task_worklogs_user_date
  ON task_worklogs(user_id, work_date DESC, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_task_worklogs_project_date
  ON task_worklogs(project_id, work_date DESC, created_at DESC);

CREATE TABLE IF NOT EXISTS audit_logs (
  id VARCHAR(20) PRIMARY KEY,
  user_id VARCHAR(20),
  actor_name VARCHAR(120),
  action VARCHAR(50),
  detail TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_audit_user ON audit_logs(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_stages_project ON project_stages(project_id, stage_number);
CREATE INDEX IF NOT EXISTS idx_documents_project ON project_documents(project_id, category);
CREATE INDEX IF NOT EXISTS idx_notifications_role ON notifications(user_role, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_approvals_status ON approval_requests(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_tasks_project_due ON tasks(project_id, due_date ASC);

-- Task prerequisites / dependency graph
CREATE TABLE IF NOT EXISTS task_dependencies (
  id BIGSERIAL PRIMARY KEY,
  task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  depends_on_task_id INTEGER NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_task_dependency_pair UNIQUE(task_id, depends_on_task_id),
  CONSTRAINT chk_task_dependency_not_self CHECK (task_id <> depends_on_task_id)
);
CREATE INDEX IF NOT EXISTS idx_task_dependencies_prerequisite ON task_dependencies(depends_on_task_id);
CREATE INDEX IF NOT EXISTS idx_task_dependencies_task ON task_dependencies(task_id);


-- Project milestones and planned task schedule
CREATE TABLE IF NOT EXISTS project_milestones (
  id BIGSERIAL PRIMARY KEY,
  project_id VARCHAR(20) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
  title VARCHAR(160) NOT NULL,
  description VARCHAR(1000),
  target_date DATE,
  completed_date DATE,
  progress INTEGER NOT NULL DEFAULT 0 CHECK (progress >= 0 AND progress <= 100),
  status VARCHAR(20) NOT NULL DEFAULT 'OPEN'
    CHECK (status IN ('OPEN', 'IN_PROGRESS', 'COMPLETED')),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_project_milestones_project_target
  ON project_milestones(project_id, target_date, id);
CREATE INDEX IF NOT EXISTS idx_tasks_project_schedule
  ON tasks(project_id, start_date, due_date);


-- Project resource allocation and risk register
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
CREATE INDEX IF NOT EXISTS idx_resource_allocations_project_dates ON project_resource_allocations(project_id, start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_resource_allocations_user_dates ON project_resource_allocations(user_id, start_date, end_date);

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
  status VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'MITIGATING', 'RESOLVED', 'CLOSED')),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_project_risks_project_status ON project_risks(project_id, status, updated_at DESC);


-- Employee timesheet submission and approval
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


-- HR shift scheduling, payroll records and employee document metadata
CREATE TABLE IF NOT EXISTS employee_shifts (
  id BIGSERIAL PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  employee_name VARCHAR(120) NOT NULL,
  shift_name VARCHAR(80) NOT NULL,
  shift_date DATE NOT NULL,
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  break_minutes INTEGER NOT NULL DEFAULT 0 CHECK (break_minutes BETWEEN 0 AND 240),
  notes VARCHAR(500),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_employee_shift_day UNIQUE (user_id, shift_date)
);
CREATE INDEX IF NOT EXISTS idx_employee_shift_date ON employee_shifts(user_id, shift_date);

CREATE TABLE IF NOT EXISTS employee_payroll (
  id BIGSERIAL PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id),
  employee_name VARCHAR(120) NOT NULL,
  pay_period VARCHAR(7) NOT NULL CHECK (pay_period ~ '^\\d{4}-(0[1-9]|1[0-2])$'),
  basic_pay NUMERIC(14,2) NOT NULL CHECK (basic_pay >= 0),
  allowances NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (allowances >= 0),
  deductions NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (deductions >= 0),
  net_pay NUMERIC(14,2) NOT NULL CHECK (net_pay >= 0),
  status VARCHAR(20) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','APPROVED','PAID','CANCELLED')),
  payment_date DATE,
  remarks VARCHAR(500),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_employee_payroll_period UNIQUE (user_id, pay_period)
);
CREATE INDEX IF NOT EXISTS idx_employee_payroll_period ON employee_payroll(pay_period DESC);

CREATE TABLE IF NOT EXISTS employee_documents (
  id BIGSERIAL PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  employee_name VARCHAR(120) NOT NULL,
  document_type VARCHAR(80) NOT NULL,
  file_name VARCHAR(255) NOT NULL,
  storage_key VARCHAR(80) NOT NULL,
  uploaded_by VARCHAR(20) NOT NULL REFERENCES users(id),
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','VERIFIED','REJECTED')),
  remarks VARCHAR(500),
  uploaded_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_employee_documents_user ON employee_documents(user_id, uploaded_at DESC);


-- Ten-integration ERP operations extension (see V20261229_15 migration)
CREATE TABLE IF NOT EXISTS training_courses (
 id BIGSERIAL PRIMARY KEY, title VARCHAR(160) NOT NULL, description VARCHAR(2000),
 provider VARCHAR(160), duration_hours NUMERIC(7,2) NOT NULL DEFAULT 0 CHECK(duration_hours>=0),
 mandatory BOOLEAN NOT NULL DEFAULT FALSE, active BOOLEAN NOT NULL DEFAULT TRUE,
 created_by VARCHAR(20) NOT NULL REFERENCES users(id), created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS employee_training_records (
 id BIGSERIAL PRIMARY KEY, course_id BIGINT NOT NULL REFERENCES training_courses(id),
 user_id VARCHAR(20) NOT NULL REFERENCES users(id), assigned_by VARCHAR(20) NOT NULL REFERENCES users(id),
 due_date DATE, status VARCHAR(20) NOT NULL DEFAULT 'ASSIGNED' CHECK(status IN('ASSIGNED','IN_PROGRESS','COMPLETED','WAIVED')),
 completed_at TIMESTAMP, remarks VARCHAR(500), created_at TIMESTAMP NOT NULL DEFAULT NOW(), UNIQUE(course_id,user_id)
);
CREATE INDEX IF NOT EXISTS idx_training_user_status ON employee_training_records(user_id,status);
CREATE TABLE IF NOT EXISTS vendors (
 id BIGSERIAL PRIMARY KEY, name VARCHAR(160) NOT NULL, contact_person VARCHAR(120), phone VARCHAR(30),
 email VARCHAR(160), address VARCHAR(500), tax_reference VARCHAR(40), category VARCHAR(80),
 status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK(status IN('ACTIVE','INACTIVE','BLOCKED')),
 notes VARCHAR(1000), created_by VARCHAR(20) NOT NULL REFERENCES users(id), created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_vendors_email ON vendors(LOWER(email)) WHERE email IS NOT NULL AND email<>'';
CREATE TABLE IF NOT EXISTS purchase_requests (
 id BIGSERIAL PRIMARY KEY, project_id VARCHAR(20) NOT NULL REFERENCES projects(id),
 vendor_id BIGINT REFERENCES vendors(id), requested_by VARCHAR(20) NOT NULL REFERENCES users(id),
 item_name VARCHAR(160) NOT NULL, quantity NUMERIC(14,3) NOT NULL CHECK(quantity>0), unit VARCHAR(30) NOT NULL,
 estimated_unit_cost NUMERIC(14,2) NOT NULL CHECK(estimated_unit_cost>=0),
 estimated_total NUMERIC(16,2) NOT NULL CHECK(estimated_total>=0), needed_by DATE, justification VARCHAR(1000),
 status VARCHAR(20) NOT NULL DEFAULT 'SUBMITTED' CHECK(status IN('SUBMITTED','APPROVED','REJECTED','ORDERED','RECEIVED','CANCELLED')),
 reviewed_by VARCHAR(20) REFERENCES users(id), reviewed_at TIMESTAMP, review_remarks VARCHAR(500), created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_purchase_requests_project_status ON purchase_requests(project_id,status,created_at DESC);
CREATE TABLE IF NOT EXISTS material_consumptions (
 id BIGSERIAL PRIMARY KEY, project_id VARCHAR(20) NOT NULL REFERENCES projects(id),
 material_name VARCHAR(120) NOT NULL, quantity NUMERIC(14,3) NOT NULL CHECK(quantity>0), unit VARCHAR(30) NOT NULL,
 unit_cost NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK(unit_cost>=0), stage_number INTEGER, consumed_on DATE NOT NULL DEFAULT CURRENT_DATE,
 recorded_by VARCHAR(20) NOT NULL REFERENCES users(id), remarks VARCHAR(500), created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_material_consumption_project_date ON material_consumptions(project_id,consumed_on DESC);
CREATE TABLE IF NOT EXISTS equipment_assets (
 id BIGSERIAL PRIMARY KEY, project_id VARCHAR(20) REFERENCES projects(id), asset_name VARCHAR(160) NOT NULL,
 asset_code VARCHAR(60) UNIQUE, category VARCHAR(80), serial_number VARCHAR(100), location VARCHAR(160),
 condition_status VARCHAR(20) NOT NULL DEFAULT 'GOOD' CHECK(condition_status IN('NEW','GOOD','FAIR','POOR','OUT_OF_SERVICE')),
 acquired_on DATE, next_maintenance_on DATE, notes VARCHAR(500), created_by VARCHAR(20) NOT NULL REFERENCES users(id),
 created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS equipment_maintenance (
 id BIGSERIAL PRIMARY KEY, equipment_id BIGINT NOT NULL REFERENCES equipment_assets(id) ON DELETE CASCADE,
 maintenance_date DATE NOT NULL DEFAULT CURRENT_DATE, maintenance_type VARCHAR(80) NOT NULL,
 cost NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK(cost>=0), performed_by VARCHAR(120), next_due_date DATE,
 remarks VARCHAR(500), recorded_by VARCHAR(20) NOT NULL REFERENCES users(id), created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS site_inspections (
 id BIGSERIAL PRIMARY KEY, project_id VARCHAR(20) NOT NULL REFERENCES projects(id), title VARCHAR(160) NOT NULL,
 inspection_type VARCHAR(80) NOT NULL, scheduled_on DATE NOT NULL, inspector_id VARCHAR(20) REFERENCES users(id),
 status VARCHAR(20) NOT NULL DEFAULT 'SCHEDULED' CHECK(status IN('SCHEDULED','IN_PROGRESS','PASSED','FAILED','FOLLOW_UP')),
 findings VARCHAR(2000), corrective_action VARCHAR(1000), completed_at TIMESTAMP,
 created_by VARCHAR(20) NOT NULL REFERENCES users(id), created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_site_inspections_project_date ON site_inspections(project_id,scheduled_on DESC);
CREATE TABLE IF NOT EXISTS supplier_invoices (
 id BIGSERIAL PRIMARY KEY, project_id VARCHAR(20) REFERENCES projects(id), vendor_id BIGINT REFERENCES vendors(id),
 invoice_number VARCHAR(80) NOT NULL, invoice_date DATE NOT NULL, due_date DATE,
 amount NUMERIC(16,2) NOT NULL CHECK(amount>0), paid_amount NUMERIC(16,2) NOT NULL DEFAULT 0 CHECK(paid_amount>=0 AND paid_amount<=amount),
 status VARCHAR(20) NOT NULL DEFAULT 'UNPAID' CHECK(status IN('UNPAID','PART_PAID','PAID','OVERDUE','CANCELLED')),
 notes VARCHAR(500), created_by VARCHAR(20) NOT NULL REFERENCES users(id), created_at TIMESTAMP NOT NULL DEFAULT NOW(),
 UNIQUE(vendor_id,invoice_number)
);
CREATE INDEX IF NOT EXISTS idx_supplier_invoices_due ON supplier_invoices(due_date,status);


CREATE TABLE IF NOT EXISTS supplier_invoice_payments (
 id BIGSERIAL PRIMARY KEY, invoice_id BIGINT NOT NULL REFERENCES supplier_invoices(id) ON DELETE CASCADE,
 amount NUMERIC(16,2) NOT NULL CHECK(amount>0), payment_date DATE NOT NULL DEFAULT CURRENT_DATE,
 reference VARCHAR(120), remarks VARCHAR(500), recorded_by VARCHAR(20) NOT NULL REFERENCES users(id),
 created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_invoice_payments_invoice_date ON supplier_invoice_payments(invoice_id,payment_date DESC);
