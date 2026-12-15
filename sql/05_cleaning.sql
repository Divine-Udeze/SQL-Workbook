DROP TABLE IF EXISTS raw_claims;

-- Messy raw data: inconsistent case, stray spaces, text dates, text amounts, blanks, duplicates
CREATE TABLE raw_claims (
  id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  farmer_name TEXT,
  county      TEXT,
  crop        TEXT,
  amount      TEXT,
  filed_on    TEXT,
  status      TEXT
);

INSERT INTO raw_claims (farmer_name, county, crop, amount, filed_on, status) VALUES
  ('  wanjiru kamau ', 'KIAMBU',  'maize',  '15,000', '2026-03-10', 'Approved'),
  ('Otieno ODHIAMBO',  'kisumu',  'Rice',   '5000',   '15/04/2026', 'rejected'),
  ('amina hassan',     'Garissa', 'MAIZE',  '42000',  '2026-05-01', ' APPROVED '),
  ('Amina Hassan',     'garissa', 'Maize',  '42000',  '2026-05-01', 'approved'),
  ('Kipchoge Rono',    'Nakuru',  NULL,     '55,000', '2026-06-25', 'approved'),
  ('mary njeri',       '',        'Coffee', 'N/A',    '2026-07-19', 'pending'),
  ('Peter Mwangi',     'Kiambu',  'Beans',  '8000',   '2026-13-45', 'pending'),
  ('grace chebet',     'Kericho', 'tea',    '7,500',  '08/08/2026', 'Approved');

-- 1. Trim + case: normalize text
SELECT id,
       INITCAP(TRIM(farmer_name)) AS farmer_name,
       INITCAP(TRIM(county))      AS county,
       INITCAP(TRIM(crop))        AS crop,
       LOWER(TRIM(status))        AS status
FROM raw_claims;

-- 2. Handle blanks and NULLs
SELECT id,
       NULLIF(TRIM(county), '')            AS county_null_if_blank,
       COALESCE(NULLIF(TRIM(crop), ''), 'Unknown') AS crop_filled
FROM raw_claims;

-- 3. Clean numbers: strip commas, turn junk into NULL
SELECT id, amount,
       CASE
         WHEN REPLACE(amount, ',', '') ~ '^[0-9]+(\.[0-9]+)?$'
         THEN REPLACE(amount, ',', '')::NUMERIC
         ELSE NULL
       END AS amount_clean
FROM raw_claims;

-- 4. Clean dates: two formats, one invalid
SELECT id, filed_on,
       CASE
         WHEN filed_on ~ '^\d{4}-\d{2}-\d{2}$'
              AND SUBSTRING(filed_on, 6, 2)::INT BETWEEN 1 AND 12
              AND SUBSTRING(filed_on, 9, 2)::INT BETWEEN 1 AND 31
           THEN filed_on::DATE
         WHEN filed_on ~ '^\d{2}/\d{2}/\d{4}$'
           THEN TO_DATE(filed_on, 'DD/MM/YYYY')
         ELSE NULL
       END AS filed_on_clean
FROM raw_claims;

-- 5. Put it together in a clean table (CTE + CREATE TABLE AS)
DROP TABLE IF EXISTS clean_claims;

CREATE TABLE clean_claims AS
WITH cleaned AS (
  SELECT id,
         INITCAP(TRIM(farmer_name)) AS farmer_name,
         INITCAP(NULLIF(TRIM(county), '')) AS county,
         INITCAP(COALESCE(NULLIF(TRIM(crop), ''), 'Unknown')) AS crop,
         CASE WHEN REPLACE(amount, ',', '') ~ '^[0-9]+(\.[0-9]+)?$'
              THEN REPLACE(amount, ',', '')::NUMERIC END AS amount,
         CASE
           WHEN filed_on ~ '^\d{4}-\d{2}-\d{2}$'
                AND SUBSTRING(filed_on, 6, 2)::INT BETWEEN 1 AND 12
                AND SUBSTRING(filed_on, 9, 2)::INT BETWEEN 1 AND 31
             THEN filed_on::DATE
           WHEN filed_on ~ '^\d{2}/\d{2}/\d{4}$'
             THEN TO_DATE(filed_on, 'DD/MM/YYYY')
         END AS filed_on,
         LOWER(TRIM(status)) AS status
  FROM raw_claims
)
SELECT * FROM cleaned;

SELECT * FROM clean_claims ORDER BY id;

-- 6. Find duplicates
SELECT farmer_name, crop, amount, filed_on, COUNT(*) AS copies
FROM clean_claims
GROUP BY farmer_name, crop, amount, filed_on
HAVING COUNT(*) > 1;

-- 7. Remove duplicates, keeping the lowest id
DELETE FROM clean_claims
WHERE id IN (
  SELECT id FROM (
    SELECT id,
           ROW_NUMBER() OVER (
             PARTITION BY farmer_name, crop, amount, filed_on
             ORDER BY id
           ) AS rn
    FROM clean_claims
  ) t
  WHERE rn > 1
);

-- 8. Date functions
SELECT id, filed_on,
       EXTRACT(MONTH FROM filed_on)          AS month_num,
       TO_CHAR(filed_on, 'Mon YYYY')         AS month_label,
       DATE_TRUNC('month', filed_on)::DATE   AS month_start,
       CURRENT_DATE - filed_on               AS days_ago
FROM clean_claims
WHERE filed_on IS NOT NULL
ORDER BY filed_on;

-- 9. Claims per month
SELECT DATE_TRUNC('month', filed_on)::DATE AS month,
       COUNT(*) AS claims,
       SUM(amount) AS total
FROM clean_claims
WHERE filed_on IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- 10. String functions
SELECT farmer_name,
       LENGTH(farmer_name)                      AS name_length,
       SPLIT_PART(farmer_name, ' ', 1)          AS first_name,
       SPLIT_PART(farmer_name, ' ', 2)          AS last_name,
       UPPER(LEFT(farmer_name, 3))              AS code,
       farmer_name || ' (' || COALESCE(county, 'n/a') || ')' AS label
FROM clean_claims;

-- 11. Data quality report: how many bad values did cleaning catch?
SELECT
  COUNT(*)                                          AS total_rows,
  COUNT(*) FILTER (WHERE amount IS NULL)            AS bad_amounts,
  COUNT(*) FILTER (WHERE filed_on IS NULL)          AS bad_dates,
  COUNT(*) FILTER (WHERE county IS NULL)            AS missing_county
FROM clean_claims;