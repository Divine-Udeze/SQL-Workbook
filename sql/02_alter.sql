ALTER TABLE farmers ADD COLUMN phone TEXT;
ALTER TABLE farmers DROP COLUMN phone;

-- What ON DELETE CASCADE would change:
ALTER TABLE farms DROP CONSTRAINT farms_farmer_id_fkey;
ALTER TABLE farms ADD CONSTRAINT farms_farmer_id_fkey
  FOREIGN KEY (farmer_id) REFERENCES farmers(id) ON DELETE CASCADE;
  