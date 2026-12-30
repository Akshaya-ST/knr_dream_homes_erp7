-- Employee attendance correction requests with HR review audit fields.
CREATE TABLE IF NOT EXISTS attendance_regularization_requests (
  id VARCHAR(40) PRIMARY KEY,
  user_id VARCHAR(20) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  attendance_date DATE NOT NULL,
  requested_check_in TIMESTAMP,
  requested_check_out TIMESTAMP,
  reason TEXT NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
    CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
  reviewer_id VARCHAR(20) REFERENCES users(id),
  reviewer_remarks TEXT,
  reviewed_at TIMESTAMP,
  created_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT ck_regularization_has_time CHECK (
    requested_check_in IS NOT NULL OR requested_check_out IS NOT NULL
  ),
  CONSTRAINT ck_regularization_time_order CHECK (
    requested_check_out IS NULL OR requested_check_in IS NULL
    OR requested_check_out >= requested_check_in
  )
);
CREATE INDEX IF NOT EXISTS idx_regularization_user_created
  ON attendance_regularization_requests(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_regularization_status_created
  ON attendance_regularization_requests(status, created_at DESC);
