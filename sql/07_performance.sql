-- Day 7: indexes, EXPLAIN and transactions
DROP TABLE IF EXISTS perf_claims CASCADE;

CREATE TABLE perf_claims (
  id        INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  farm_id   INT NOT NULL,
  amount    NUMERIC(10,2) NOT NULL,
  status    TEXT NOT NULL,
  filed_on  DATE NOT NULL
);

INSERT INTO perf_claims (farm_id, amount, status, filed_on)
SELECT (random() * 1000)::INT + 1,
       ROUND((random() * 50000 + 500)::NUMERIC, 2),
       (ARRAY['pending','approved','rejected'])[floor(random() * 3)::INT + 1],
       DATE '2025-01-01' + (random() * 700)::INT
FROM generate_series(1, 200000);

ANALYZE perf_claims;

-- 1. No index on farm_id: expect "Seq Scan"
EXPLAIN ANALYZE
SELECT * FROM perf_claims WHERE farm_id = 500;

-- 2. Add an index, refresh stats, run the same query: expect Index/Bitmap scan
CREATE INDEX idx_perf_farm_id ON perf_claims (farm_id);
ANALYZE perf_claims;

EXPLAIN ANALYZE
SELECT * FROM perf_claims WHERE farm_id = 500;

-- 3. Filter on two columns, no matching index yet
EXPLAIN ANALYZE
SELECT * FROM perf_claims
WHERE status = 'approved' AND filed_on >= '2026-06-01';

-- 4. Composite index (equality column first, range column second)
CREATE INDEX idx_perf_status_filed ON perf_claims (status, filed_on);
ANALYZE perf_claims;

EXPLAIN ANALYZE
SELECT * FROM perf_claims
WHERE status = 'approved' AND filed_on >= '2026-06-01';

-- 5. Filtering only on the second column of the composite index
EXPLAIN ANALYZE
SELECT COUNT(*) FROM perf_claims WHERE filed_on = '2026-03-15';

-- 6. A function on a column defeats a plain index
EXPLAIN ANALYZE
SELECT COUNT(*) FROM perf_claims WHERE UPPER(status) = 'APPROVED';

-- 7. Partial index: only the rows you query often
CREATE INDEX idx_perf_pending ON perf_claims (filed_on) WHERE status = 'pending';
ANALYZE perf_claims;

EXPLAIN ANALYZE
SELECT * FROM perf_claims
WHERE status = 'pending' AND filed_on = '2026-03-15';

-- 8. Every index and its size
SELECT indexname, pg_size_pretty(pg_relation_size(indexname::regclass)) AS size
FROM pg_indexes
WHERE tablename = 'perf_claims';

-- 9. Transactions: change things, then undo
BEGIN;
UPDATE perf_claims SET status = 'rejected' WHERE farm_id = 500;
SELECT status, COUNT(*) FROM perf_claims WHERE farm_id = 500 GROUP BY status;
ROLLBACK;
SELECT status, COUNT(*) FROM perf_claims WHERE farm_id = 500 GROUP BY status;

-- 10. Materialized view: store an expensive summary
DROP MATERIALIZED VIEW IF EXISTS perf_monthly_summary;

CREATE MATERIALIZED VIEW perf_monthly_summary AS
SELECT DATE_TRUNC('month', filed_on)::DATE AS month,
       status,
       COUNT(*)    AS claims,
       SUM(amount) AS total
FROM perf_claims
GROUP BY 1, 2;

SELECT * FROM perf_monthly_summary ORDER BY month, status LIMIT 10;

REFRESH MATERIALIZED VIEW perf_monthly_summary;