DROP TABLE IF EXISTS warmup_farmers;

CREATE TABLE warmup_farmers (
  id         INT PRIMARY KEY,
  name       TEXT NOT NULL,
  county     TEXT NOT NULL,
  crop       TEXT NOT NULL,
  acres      NUMERIC(6,2) NOT NULL
);

INSERT INTO warmup_farmers (id, name, county, crop, acres) VALUES
  (1,  'Wanjiru Kamau',   'Kiambu', 'Maize',   3.5),
  (2,  'Otieno Odhiambo', 'Kisumu', 'Rice',    5.0),
  (3,  'Amina Hassan',    'Garissa','Maize',   2.8),
  (4,  'Kipchoge Rono',   'Nakuru', 'Wheat',  10.0),
  (5,  'Mary Njeri',      'Meru',   'Coffee',  2.0),
  (6,  'Peter Mwangi',    'Kiambu', 'Beans',   1.2),
  (7,  'Achieng Otieno',  'Kisumu', 'Maize',   4.5),
  (8,  'Hassan Abdi',     'Garissa','Sorghum', 4.0),
  (9,  'Jane Wambui',     'Nakuru', 'Maize',   6.0),
  (10, 'Samuel Kiptoo',   'Nakuru', 'Wheat',   8.5);

-- 1. SELECT: all rows, then specific columns
SELECT * FROM warmup_farmers;
SELECT name, county FROM warmup_farmers;

-- 2. WHERE: filter rows
SELECT * FROM warmup_farmers WHERE crop = 'Maize';
SELECT * FROM warmup_farmers WHERE acres > 4 AND county = 'Nakuru';

-- 3. ORDER BY: sort results
SELECT name, acres FROM warmup_farmers ORDER BY acres DESC;

-- 4. LIMIT: top 3 largest farms
SELECT name, acres FROM warmup_farmers ORDER BY acres DESC LIMIT 3;

-- 5. COUNT: how many farmers, how many grow maize
SELECT COUNT(*) FROM warmup_farmers;
SELECT COUNT(*) FROM warmup_farmers WHERE crop = 'Maize';

-- 6. GROUP BY: farmers and total acres per county
SELECT county, COUNT(*) AS farmers, SUM(acres) AS total_acres
FROM warmup_farmers
GROUP BY county
ORDER BY total_acres DESC;

-- 7. GROUP BY + HAVING: counties with more than 2 farmers
SELECT county, COUNT(*) AS farmers
FROM warmup_farmers
GROUP BY county
HAVING COUNT(*) > 2;