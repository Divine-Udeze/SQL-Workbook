# P4 SQL Workbook

A PostgreSQL workbook that analyses farmer crop-insurance claims alongside county rainfall and flood data. It covers schema design, joins, CTEs and window functions, data cleaning, CSV import, indexing, and a final report layer.

## Run it

Requires Docker Desktop.

```
chmod +x run_all.sh
./run_all.sh
```

This wipes and rebuilds the database from scratch, runs every SQL file in order, loads `data/rainfall.csv`, and ends with a row-count check (7 farmers, 9 farms, 12 claims, 25 rainfall rows).

To run a single file:

```
docker compose up -d
docker compose exec -T db psql -U divine -d workbook < sql/08_final_report.sql
```

## Schema

- `farmers` (id, name, email, county, created_at)
- `farms` (id, farmer_id, crop, size_acres)
- `claims` (id, farm_id, amount, status, filed_on)
- `rainfall` (county, month, rainfall_mm, flood_events)

## What each file covers

| File | Topic |
|------|-------|
| `01_warmup.sql` | SELECT, WHERE, ORDER BY, LIMIT, COUNT, GROUP BY, HAVING |
| `02_schema.sql`, `02_seed.sql` | Tables, keys, constraints, seed data |
| `02_break_it.sql` | Deliberately violating constraints (these errors are expected) |
| `02_alter.sql` | ALTER TABLE, ON DELETE CASCADE |
| `03_joins.sql` | Inner and left joins, anti-joins, aggregates over joins |
| `04_cte_window.sql` | Subqueries, CTEs, ranking, running totals, LAG |
| `05_cleaning.sql` | Trimming, casing, NULL handling, safe casts, de-duplication, dates |
| `06_import.sql`, `06_analysis.sql` | CSV import via a text staging table, then cross-dataset analysis |
| `07_performance.sql` | Indexes, EXPLAIN ANALYZE, transactions, materialized views |
| `08_final_report.sql` | Reusable view, headline queries, data quality checks |

## Key findings

- 12 claims worth 228,500 in total; 137,500 of that was approved, an approval rate of 50.0%.
- Nakuru had the highest claim value (64,000) despite zero flood events, driven by one 55,000 wheat claim. Its claims don't look flood-related.
- Kisumu was the wettest county (122 mm average, 3 floods) and second by claim value (63,000).
- Garissa had the highest approval rate (66.7%); Kiambu the lowest (33.3%).
- Claims filed the month after a flood averaged 13,500, versus 5,381 in other months. Only 4 county-months followed a flood, so this is a signal worth testing, not a result.
- Data quality: Meru has claims but no rainfall data, and 2 rainfall months have missing values.

## Indexing results

On a 200,000-row table:

- Lookup by `farm_id` with no index: Seq Scan, 6.9 ms. With an index: Bitmap Index Scan, 0.25 ms (about 27x faster).
- A composite index on `(status, filed_on)` cut a two-column filter from 11.6 ms to 3.8 ms.
- Wrapping a column in a function (`UPPER(status)`) stopped the index being used (23.8 ms).
- A partial index on pending claims was the fastest and smallest (0.13 ms).

Timings vary slightly between runs because the test data is random.

## What I learned

- Load messy data into an all-text staging table first, then clean into typed columns.
- Never cast text to numbers or dates without validating it first.
- LEFT JOIN plus `IS NULL` finds rows with no related records.
- Window functions keep every row; GROUP BY collapses them.
- Indexes speed up reads but cost disk space and write speed.
- A rebuild script that runs from a clean start is the real test that the work is reproducible.

## Data note

The farmers, farms and claims are made-up sample data, and the rainfall file is a small illustrative dataset. The findings show what the queries can do, not real insurance patterns.