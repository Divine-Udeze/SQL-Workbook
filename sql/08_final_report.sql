-- Reusable view: one row per claim with farm and farmer attached
CREATE OR REPLACE VIEW v_claims_detail AS
SELECT c.id AS claim_id, f.id AS farmer_id, f.name AS farmer, f.county,
       fm.id AS farm_id, fm.crop, fm.size_acres,
       c.amount, c.status, c.filed_on
FROM claims c
JOIN farms fm  ON fm.id = c.farm_id
JOIN farmers f ON f.id = fm.farmer_id;

-- 1. Headline numbers
SELECT COUNT(*)                                   AS total_claims,
       SUM(amount)                                AS total_claimed,
       SUM(amount) FILTER (WHERE status = 'approved') AS approved_total,
       ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'approved') / COUNT(*), 1) AS approval_rate_pct
FROM v_claims_detail;

-- 2. County scorecard: claims alongside rainfall and floods
WITH county_claims AS (
  SELECT county,
         COUNT(*)    AS claims,
         SUM(amount) AS total_claimed,
         ROUND(100.0 * COUNT(*) FILTER (WHERE status = 'approved') / COUNT(*), 1) AS approval_rate_pct
  FROM v_claims_detail
  GROUP BY county
),
county_rain AS (
  SELECT county,
         ROUND(AVG(rainfall_mm), 1) AS avg_rainfall_mm,
         SUM(flood_events)          AS flood_events
  FROM rainfall
  GROUP BY county
)
SELECT cc.county, cc.claims, cc.total_claimed, cc.approval_rate_pct,
       cr.avg_rainfall_mm, cr.flood_events
FROM county_claims cc
LEFT JOIN county_rain cr USING (county)
ORDER BY cc.total_claimed DESC;

-- 3. Do claims follow floods with a one-month lag?
WITH monthly AS (
  SELECT r.county, r.month,
         LAG(r.flood_events) OVER (PARTITION BY r.county ORDER BY r.month) AS prev_floods,
         COALESCE(s.total_claimed, 0) AS total_claimed
  FROM rainfall r
  LEFT JOIN county_month_summary s
         ON s.county = r.county AND s.month = r.month
)
SELECT (COALESCE(prev_floods, 0) > 0) AS flood_last_month,
       COUNT(*)                       AS county_months,
       ROUND(AVG(total_claimed), 0)   AS avg_claimed
FROM monthly
GROUP BY 1;

-- 4. Top farmers by claim value, ranked
SELECT farmer, county, COUNT(*) AS claims, SUM(amount) AS total_claimed,
       RANK() OVER (ORDER BY SUM(amount) DESC) AS rnk
FROM v_claims_detail
GROUP BY farmer, county
ORDER BY rnk;

-- 5. Crop breakdown
SELECT crop, COUNT(*) AS claims, SUM(amount) AS total_claimed,
       ROUND(AVG(amount), 0) AS avg_claim
FROM v_claims_detail
GROUP BY crop
ORDER BY total_claimed DESC;

-- 6. Largest claim in each county
WITH ranked AS (
  SELECT county, farmer, crop, amount, filed_on,
         ROW_NUMBER() OVER (PARTITION BY county ORDER BY amount DESC) AS rn
  FROM v_claims_detail
)
SELECT county, farmer, crop, amount, filed_on
FROM ranked
WHERE rn = 1
ORDER BY amount DESC;

-- 7. Data quality checks
SELECT 'farmers with no farms' AS check_name, COUNT(*) AS rows
FROM farmers f WHERE NOT EXISTS (SELECT 1 FROM farms fm WHERE fm.farmer_id = f.id)
UNION ALL
SELECT 'farms with no claims', COUNT(*)
FROM farms fm WHERE NOT EXISTS (SELECT 1 FROM claims c WHERE c.farm_id = fm.id)
UNION ALL
SELECT 'counties with claims but no rainfall data', COUNT(DISTINCT county)
FROM v_claims_detail
WHERE county NOT IN (SELECT county FROM rainfall)
UNION ALL
SELECT 'rainfall months with missing values', COUNT(*)
FROM rainfall WHERE rainfall_mm IS NULL;