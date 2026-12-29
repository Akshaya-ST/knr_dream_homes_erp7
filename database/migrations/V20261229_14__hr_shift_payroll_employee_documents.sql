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
  pay_period VARCHAR(7) NOT NULL CHECK (pay_period ~ '^\d{4}-(0[1-9]|1[0-2])$'),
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
