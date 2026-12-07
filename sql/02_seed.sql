INSERT INTO farmers (name, email, county) VALUES
  ('Wanjiru Kamau', 'wanjiru@example.com', 'Kiambu'),
  ('Otieno Odhiambo', 'otieno@example.com', 'Kisumu'),
  ('Amina Hassan', 'amina@example.com', 'Garissa'),
  ('Kipchoge Rono', 'kipchoge@example.com', 'Nakuru'),
  ('Mary Njeri', 'mary@example.com', 'Meru');

INSERT INTO farms (farmer_id, crop, size_acres) VALUES
  (1, 'Maize', 3.5), (1, 'Beans', 1.2),
  (2, 'Rice', 5.0),  (3, 'Maize', 2.8),
  (3, 'Sorghum', 4.0), (4, 'Wheat', 10.0),
  (5, 'Coffee', 2.0), (5, 'Tea', 1.5);

INSERT INTO claims (farm_id, amount, status, filed_on) VALUES
  (1, 15000, 'approved', '2026-03-10'),
  (1, 8000,  'pending',  '2026-04-02'),
  (2, 5000,  'rejected', '2026-04-15'),
  (3, 42000, 'approved', '2026-05-01'),
  (4, 12000, 'approved', '2026-05-20'),
  (5, 30000, 'pending',  '2026-06-11'),
  (6, 55000, 'approved', '2026-06-25'),
  (6, 9000,  'rejected', '2026-07-03'),
  (7, 18000, 'pending',  '2026-07-19'),
  (8, 7500,  'approved', '2026-08-08'),
  (3, 21000, 'pending',  '2026-08-30'),
  (4, 6000,  'approved', '2026-09-14');