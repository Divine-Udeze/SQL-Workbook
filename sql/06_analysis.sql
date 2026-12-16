-- Clean table with real types, duplicates removed
DROP VIEW IF EXISTS county_month_summary;
DROP TABLE IF EXISTS rainfall;

CREATE TABLE rainfall AS
WITH cleaned AS (
  SELECT INITCAP(TRIM(county)) AS county,
         TO_DATE(TRIM(month) || '-01', 'YYYY-MM-DD') AS month,
         CASE WHEN TRIM(rainfall_mm) ~ '^[0-9]+(\.[0-9]+)?$'
              THEN TRIM(rainfall_mm)::NUMERIC END AS rainfall_mm,
         COALESCE(NULLIF(TRIM(flood_events), '')::INT, 0) AS flood_events
  FROM raw_rainfall
),
ranked AS (
  SELECT *,
         ROW_NUMBER() OVER (PARTITION BY county, month ORDER BY rainfall_mm NULLS LAST) AS rn
  FROM cleaned
)
SELECT county, month, rainfall_mm, flood_events
FROM ranked
WHERE rn = 1;

ALTER TABLE rainfall ADD PRIMARY KEY (county, month);

-- 1. Sanity check
SELECT COUNT(*) AS rows,
       COUNT(*) FILTER (WHERE rainfall_mm IS NULL) AS missing_rainfall
FROM rainfall;

-- 2. Rainfall summary per county
SELECT county,
       ROUND(AVG(rainfall_mm), 1) AS avg_mm,
       MAX(rainfall_mm)           AS max_mm,
       SUM(flood_events)          AS floods
FROM rainfall
GROUP BY county
ORDER BY avg_mm DESC;

-- 3. Wettest month per county (CTE + window)
WITH ranked AS (
  SELECT county, month, rainfall_mm,
         RANK() OVER (PARTITION BY county ORDER BY rainfall_mm DESC NULLS LAST) AS rnk
  FROM rainfall
)
SELECT county, TO_CHAR(month, 'Mon YYYY') AS wettest_month, rainfall_mm
FROM ranked
WHERE rnk = 1
ORDER BY rainfall_mm DESC;

-- 4. Rainfall alongside claims, by county and month
WITH monthly_claims AS (
  SELECT f.county,
         DATE_TRUNC('month', c.filed_on)::DATE AS month,
         COUNT(*)      AS claims,
         SUM(c.amount) AS total_claimed
  FROM claims c
  JOIN farms fm  ON fm.id = c.farm_id
  JOIN farmers f ON f.id = fm.farmer_id
  GROUP BY 1, 2
)
SELECT r.county,
       TO_CHAR(r.month, 'Mon YYYY') AS month,
       r.rainfall_mm,
       r.flood_events,
       COALESCE(mc.claims, 0)        AS claims,
       COALESCE(mc.total_claimed, 0) AS total_claimed
FROM rainfall r
LEFT JOIN monthly_claims mc
       ON mc.county = r.county AND mc.month = r.month
ORDER BY r.county, r.month;

-- 5. Flood months vs non-flood months: average claim value
WITH monthly_claims AS (
  SELECT f.county,
         DATE_TRUNC('month', c.filed_on)::DATE AS month,
         SUM(c.amount) AS total_claimed
  FROM claims c
  JOIN farms fm  ON fm.id = c.farm_id
  JOIN farmers f ON f.id = fm.farmer_id
  GROUP BY 1, 2
)
SELECT (r.flood_events > 0) AS had_flood,
       COUNT(*) AS county_months,
       ROUND(AVG(COALESCE(mc.total_claimed, 0)), 0) AS avg_claimed
FROM rainfall r
LEFT JOIN monthly_claims mc
       ON mc.county = r.county AND mc.month = r.month
GROUP BY 1;

-- 6. Does heavier rain go with bigger claims? (correlation)
WITH monthly_claims AS (
  SELECT f.county,
         DATE_TRUNC('month', c.filed_on)::DATE AS month,
         SUM(c.amount) AS total_claimed
  FROM claims c
  JOIN farms fm  ON fm.id = c.farm_id
  JOIN farmers f ON f.id = fm.farmer_id
  GROUP BY 1, 2
)
SELECT ROUND(CORR(r.rainfall_mm, COALESCE(mc.total_claimed, 0))::NUMERIC, 2) AS rainfall_vs_claims
FROM rainfall r
LEFT JOIN monthly_claims mc
       ON mc.county = r.county AND mc.month = r.month
WHERE r.rainfall_mm IS NOT NULL;

-- 7. Month-over-month rainfall change (LAG)
SELECT county, month, rainfall_mm,
       rainfall_mm - LAG(rainfall_mm) OVER (PARTITION BY county ORDER BY month) AS change_mm
FROM rainfall
ORDER BY county, month;

-- 8. Save the useful join as a view
CREATE OR REPLACE VIEW county_month_summary AS
SELECT r.county, r.month, r.rainfall_mm, r.flood_events,
       COALESCE(COUNT(c.id), 0)      AS claims,
       COALESCE(SUM(c.amount), 0)    AS total_claimed
FROM rainfall r
LEFT JOIN farmers f ON f.county = r.county
LEFT JOIN farms fm  ON fm.farmer_id = f.id
LEFT JOIN claims c  ON c.farm_id = fm.id
                   AND DATE_TRUNC('month', c.filed_on)::DATE = r.month
GROUP BY r.county, r.month, r.rainfall_mm, r.flood_events;

SELECT * FROM county_month_summary ORDER BY county, month LIMIT 10;