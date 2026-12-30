CREATE TABLE IF NOT EXISTS employee_salary_structures (
  id BIGSERIAL PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  employee_name VARCHAR(120) NOT NULL,
  basic_pay NUMERIC(14,2) NOT NULL CHECK (basic_pay >= 0),
  allowances NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (allowances >= 0),
  deductions NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (deductions >= 0),
  effective_from DATE NOT NULL,
  updated_by VARCHAR(20) NOT NULL REFERENCES users(id),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_employee_salary_structure_user
  ON employee_salary_structures(user_id);
