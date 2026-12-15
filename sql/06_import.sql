DROP TABLE IF EXISTS raw_rainfall;

CREATE TABLE raw_rainfall (
  county       TEXT,
  month        TEXT,
  rainfall_mm  TEXT,
  flood_events TEXT
);