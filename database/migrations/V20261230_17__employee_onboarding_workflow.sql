CREATE TABLE IF NOT EXISTS employee_onboarding (
  id BIGSERIAL PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  employee_name VARCHAR(120) NOT NULL,
  start_date DATE NOT NULL,
  employment_type VARCHAR(30) NOT NULL CHECK (employment_type IN ('FULL_TIME','PART_TIME','CONTRACT','INTERN')),
  status VARCHAR(20) NOT NULL DEFAULT 'IN_PROGRESS'
    CHECK (status IN ('IN_PROGRESS','COMPLETED')),
  identity_verified BOOLEAN NOT NULL DEFAULT FALSE,
  address_verified BOOLEAN NOT NULL DEFAULT FALSE,
  education_verified BOOLEAN NOT NULL DEFAULT FALSE,
  bank_details_collected BOOLEAN NOT NULL DEFAULT FALSE,
  policy_acknowledged BOOLEAN NOT NULL DEFAULT FALSE,
  orientation_completed BOOLEAN NOT NULL DEFAULT FALSE,
  equipment_issued BOOLEAN NOT NULL DEFAULT FALSE,
  notes VARCHAR(1000),
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  updated_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_employee_onboarding_status
  ON employee_onboarding(status, updated_at DESC);
