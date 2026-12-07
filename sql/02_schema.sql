DROP TABLE IF EXISTS claims;
DROP TABLE IF EXISTS farms;
DROP TABLE IF EXISTS farmers;

CREATE TABLE farmers (
  id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name        TEXT NOT NULL,
  email       TEXT UNIQUE,
  county      TEXT NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE farms (
  id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  farmer_id   INT NOT NULL REFERENCES farmers(id),
  crop        TEXT NOT NULL,
  size_acres  NUMERIC(8,2) NOT NULL CHECK (size_acres > 0)
);

CREATE TABLE claims (
  id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  farm_id     INT NOT NULL REFERENCES farms(id),
  amount      NUMERIC(10,2) NOT NULL CHECK (amount > 0),
  status      TEXT NOT NULL DEFAULT 'pending'
              CHECK (status IN ('pending','approved','rejected')),
  filed_on    DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE INDEX idx_farms_farmer_id ON farms(farmer_id);
CREATE INDEX idx_claims_farm_id  ON claims(farm_id);