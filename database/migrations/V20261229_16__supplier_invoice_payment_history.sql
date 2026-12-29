CREATE TABLE IF NOT EXISTS supplier_invoice_payments (
  id BIGSERIAL PRIMARY KEY,
  invoice_id BIGINT NOT NULL REFERENCES supplier_invoices(id) ON DELETE CASCADE,
  amount NUMERIC(16,2) NOT NULL CHECK (amount > 0),
  payment_date DATE NOT NULL DEFAULT CURRENT_DATE,
  reference VARCHAR(120),
  remarks VARCHAR(500),
  recorded_by VARCHAR(20) NOT NULL REFERENCES users(id),
  created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_invoice_payments_invoice_date
  ON supplier_invoice_payments(invoice_id,payment_date DESC);
