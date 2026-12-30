-- Annual paid-leave entitlements and immutable deduction history.
CREATE TABLE IF NOT EXISTS leave_balances (
  id BIGSERIAL PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  leave_year INTEGER NOT NULL CHECK (leave_year BETWEEN 2000 AND 2100),
  leave_type VARCHAR(40) NOT NULL CHECK (leave_type IN ('CASUAL','SICK','EARNED')),
  entitled_days INTEGER NOT NULL CHECK (entitled_days >= 0),
  used_days INTEGER NOT NULL DEFAULT 0 CHECK (used_days >= 0 AND used_days <= entitled_days),
  updated_by VARCHAR(20) NOT NULL REFERENCES users(id),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_leave_balance_employee_year_type UNIQUE (user_id, leave_year, leave_type)
);
CREATE INDEX IF NOT EXISTS idx_leave_balance_year_user ON leave_balances(leave_year, user_id);

CREATE TABLE IF NOT EXISTS leave_balance_transactions (
  id BIGSERIAL PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  leave_request_id VARCHAR(40) NOT NULL UNIQUE REFERENCES leave_requests(id),
  leave_year INTEGER NOT NULL,
  leave_type VARCHAR(40) NOT NULL CHECK (leave_type IN ('CASUAL','SICK','EARNED')),
  days_changed INTEGER NOT NULL CHECK (days_changed < 0),
  balance_after INTEGER NOT NULL CHECK (balance_after >= 0),
  description VARCHAR(500) NOT NULL,
  created_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_leave_balance_tx_user_date
  ON leave_balance_transactions(user_id, created_at DESC);
