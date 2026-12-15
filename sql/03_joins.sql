-- Extra rows so LEFT JOIN has something to show:
-- a farmer with a farm but no claims, and a farmer with no farms
INSERT INTO farmers (name, email, county) VALUES
  ('Grace Chebet', 'grace@example.com', 'Kericho'),
  ('Brian Mutua',  'brian@example.com', 'Machakos')
ON CONFLICT (email) DO NOTHING;

INSERT INTO farms (farmer_id, crop, size_acres)
SELECT id, 'Tea', 2.5 FROM farmers
WHERE email = 'grace@example.com'
  AND NOT EXISTS (SELECT 1 FROM farms WHERE farmer_id = farmers.id);

-- 1. INNER JOIN: each farm with its owner
SELECT f.name AS farmer, fm.crop, fm.size_acres
FROM farmers f
JOIN farms fm ON fm.farmer_id = f.id
ORDER BY f.name;

-- 2. Three-table join: every claim with its farm and farmer
SELECT f.name AS farmer, fm.crop, c.amount, c.status, c.filed_on
FROM claims c
JOIN farms fm ON fm.id = c.farm_id
JOIN farmers f ON f.id = fm.farmer_id
ORDER BY c.filed_on;

-- 3. LEFT JOIN: all farmers, including those with no farms
SELECT f.name, fm.crop
FROM farmers f
LEFT JOIN farms fm ON fm.farmer_id = f.id
ORDER BY f.name;

-- 4. Anti-join: farmers with no farms at all
SELECT f.name
FROM farmers f
LEFT JOIN farms fm ON fm.farmer_id = f.id
WHERE fm.id IS NULL;

-- 5. Farms with no claims
SELECT fm.id, fm.crop, f.name AS farmer
FROM farms fm
JOIN farmers f ON f.id = fm.farmer_id
LEFT JOIN claims c ON c.farm_id = fm.id
WHERE c.id IS NULL;

-- 6. Join + GROUP BY: total claimed per farmer
SELECT f.name, COUNT(c.id) AS claims, COALESCE(SUM(c.amount), 0) AS total_claimed
FROM farmers f
LEFT JOIN farms fm ON fm.farmer_id = f.id
LEFT JOIN claims c ON c.farm_id = fm.id
GROUP BY f.name
ORDER BY total_claimed DESC;

-- 7. Approved claims only, per county
SELECT f.county, COUNT(*) AS approved_claims, SUM(c.amount) AS approved_total
FROM claims c
JOIN farms fm ON fm.id = c.farm_id
JOIN farmers f ON f.id = fm.farmer_id
WHERE c.status = 'approved'
GROUP BY f.county
ORDER BY approved_total DESC;

-- 8. HAVING: farmers with more than 20,000 in claims
SELECT f.name, SUM(c.amount) AS total_claimed
FROM farmers f
JOIN farms fm ON fm.farmer_id = f.id
JOIN claims c ON c.farm_id = fm.id
GROUP BY f.name
HAVING SUM(c.amount) > 20000;

-- 9. Self-contained subquery: claims above the average amount
SELECT id, farm_id, amount
FROM claims
WHERE amount > (SELECT AVG(amount) FROM claims)
ORDER BY amount DESC;