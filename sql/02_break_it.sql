-- 1. Nonexistent farmer (foreign key violation)
INSERT INTO farms (farmer_id, crop, size_acres) VALUES (999, 'Maize', 2);

-- 2. Negative acreage (check violation)
INSERT INTO farms (farmer_id, crop, size_acres) VALUES (1, 'Maize', -5);

-- 3. Duplicate email (unique violation)
INSERT INTO farmers (name, email, county) VALUES ('Dup', 'wanjiru@example.com', 'Kiambu');

-- 4. Bad status (check violation)
INSERT INTO claims (farm_id, amount, status) VALUES (1, 1000, 'maybe');

-- 5. Delete a farmer who still has farms (foreign key violation)
DELETE FROM farmers WHERE id = 1;