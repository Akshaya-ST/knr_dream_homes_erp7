ALTER TABLE employee_documents
  ADD COLUMN IF NOT EXISTS expiry_date DATE;

CREATE INDEX IF NOT EXISTS idx_employee_documents_expiry
  ON employee_documents(expiry_date)
  WHERE expiry_date IS NOT NULL;
