-- 1. Subquery in WHERE: farms bigger than the average farm
SELECT id, crop, size_acres
FROM farms
WHERE size_acres > (SELECT AVG(size_acres) FROM farms)
ORDER BY size_acres DESC;

-- 2. IN subquery: farmers who have at least one approved claim
SELECT name
FROM farmers
WHERE id IN (
  SELECT fm.farmer_id
  FROM farms fm
  JOIN claims c ON c.farm_id = fm.id
  WHERE c.status = 'approved'
);

-- 3. EXISTS: farmers who have filed any claim
SELECT f.name
FROM farmers f
WHERE EXISTS (
  SELECT 1
  FROM farms fm
  JOIN claims c ON c.farm_id = fm.id
  WHERE fm.farmer_id = f.id
);

-- 4. CTE: total claimed per farmer, then filter on it
WITH farmer_totals AS (
  SELECT f.id, f.name, f.county, COALESCE(SUM(c.amount), 0) AS total_claimed
  FROM farmers f
  LEFT JOIN farms fm ON fm.farmer_id = f.id
  LEFT JOIN claims c ON c.farm_id = fm.id
  GROUP BY f.id, f.name, f.county
)
SELECT name, county, total_claimed
FROM farmer_totals
WHERE total_claimed > 0
ORDER BY total_claimed DESC;

-- 5. Chained CTEs: each county's total vs the overall average county total
WITH farmer_totals AS (
  SELECT f.county, COALESCE(SUM(c.amount), 0) AS total_claimed
  FROM farmers f
  LEFT JOIN farms fm ON fm.farmer_id = f.id
  LEFT JOIN claims c ON c.farm_id = fm.id
  GROUP BY f.id, f.county
),
county_totals AS (
  SELECT county, SUM(total_claimed) AS county_total
  FROM farmer_totals
  GROUP BY county
)
SELECT county, county_total,
       ROUND((SELECT AVG(county_total) FROM county_totals), 2) AS avg_county_total
FROM county_totals
ORDER BY county_total DESC;

-- 6. Window: rank claims by amount (overall)
SELECT id, farm_id, amount,
       RANK() OVER (ORDER BY amount DESC) AS amount_rank
FROM claims;

-- 7. Window with PARTITION BY: rank claims within each farm
SELECT farm_id, id AS claim_id, amount,
       ROW_NUMBER() OVER (PARTITION BY farm_id ORDER BY amount DESC) AS rn
FROM claims
ORDER BY farm_id, rn;

-- 8. Top claim per farm (CTE + window)
WITH ranked AS (
  SELECT farm_id, id AS claim_id, amount,
         ROW_NUMBER() OVER (PARTITION BY farm_id ORDER BY amount DESC) AS rn
  FROM claims
)
SELECT farm_id, claim_id, amount
FROM ranked
WHERE rn = 1
ORDER BY farm_id;

-- 9. Running total of claims over time
SELECT filed_on, amount,
       SUM(amount) OVER (ORDER BY filed_on, id) AS running_total
FROM claims
ORDER BY filed_on, id;

-- 10. Compare each claim to the previous one (LAG)
SELECT filed_on, amount,
       LAG(amount) OVER (ORDER BY filed_on, id) AS previous_amount,
       amount - LAG(amount) OVER (ORDER BY filed_on, id) AS change
FROM claims
ORDER BY filed_on, id;

-- 11. Each claim as a % of its farm's total
SELECT farm_id, id AS claim_id, amount,
       ROUND(100.0 * amount / SUM(amount) OVER (PARTITION BY farm_id), 1) AS pct_of_farm
FROM claims
ORDER BY farm_id, claim_id;