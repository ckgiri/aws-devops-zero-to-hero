-- Day 21: a small schema to load, back up and restore.
CREATE TABLE IF NOT EXISTS orders (
    id          BIGSERIAL PRIMARY KEY,
    customer    TEXT        NOT NULL,
    amount_usd  NUMERIC(10, 2) NOT NULL CHECK (amount_usd >= 0),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS orders_created_at_idx ON orders (created_at);

-- 10,000 sample rows.
INSERT INTO orders (customer, amount_usd, created_at)
SELECT 'customer-' || (g % 250),
       round((random() * 500)::numeric, 2),
       now() - (g || ' minutes')::interval
FROM generate_series(1, 10000) AS g;

-- Least-privilege application user. Change the password, or use IAM database authentication.
DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'app_user') THEN
    CREATE ROLE app_user LOGIN PASSWORD 'change-me-now';
  END IF;
END $$;
GRANT SELECT, INSERT, UPDATE ON orders TO app_user;
GRANT USAGE ON SEQUENCE orders_id_seq TO app_user;

SELECT count(*) AS rows, sum(amount_usd) AS revenue FROM orders;
