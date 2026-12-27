-- HR attendance and leave management
-- Apply this migration once to an existing database before deploying the HR APIs.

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

CREATE INDEX IF NOT EXISTS idx_attendance_date ON attendance_records(attendance_date);
CREATE INDEX IF NOT EXISTS idx_attendance_user_date ON attendance_records(user_id, attendance_date DESC);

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

CREATE INDEX IF NOT EXISTS idx_leave_user_applied ON leave_requests(user_id, applied_at DESC);
CREATE INDEX IF NOT EXISTS idx_leave_status_applied ON leave_requests(status, applied_at DESC);
