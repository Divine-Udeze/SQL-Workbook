# P4 SQL Workbook: Notes

## Day 1: Environment and warm-up
- Set up Postgres 16 in Docker with docker-compose and connected with psql.
- `SELECT 1;` failed at first with "service db is not running" until I ran `docker compose up -d`. Docker Desktop also has to be open.
- Wrote warm-up queries covering SELECT, WHERE, ORDER BY, LIMIT, COUNT and GROUP BY.
- WHERE filters rows before grouping; HAVING filters groups after.

## Day 2: Schema, keys and constraints
- Designed three tables: farmers, farms, claims, linked by foreign keys.
- Used PRIMARY KEY (identity columns), FOREIGN KEY, NOT NULL, UNIQUE, DEFAULT and CHECK.
- Broke the schema on purpose with `02_break_it.sql`. Five errors, all expected:
  - Farm for farmer 999: foreign key violation, because that farmer doesn't exist.
  - Negative acreage: check constraint `farms_size_acres_check`.
  - Duplicate email: unique constraint `farmers_email_key`.
  - Claim status "maybe": check constraint `claims_status_check`.
  - Deleting a farmer who still has farms: foreign key violation, because farms still reference them.
- Added `ON DELETE CASCADE` to farms. Deleting farmer 1 still fails, because claims reference that farmer's farms and the claims foreign key has no cascade.
- Indexed the foreign key columns, because Postgres doesn't do that automatically and joins on them are common.

## Day 3: Joins
- INNER JOIN only returns rows that match in both tables; LEFT JOIN keeps every row from the left table and fills NULL when there is no match.
- To find rows with no related records, LEFT JOIN and then filter `WHERE right_table.id IS NULL`.
- Filters on the right table of a LEFT JOIN belong in the `ON` clause, not `WHERE`, or it silently becomes an inner join.
- `COALESCE(SUM(...), 0)` shows 0 instead of NULL for farmers with no claims.

## Day 4: Subqueries, CTEs and window functions
- A CTE (`WITH name AS (...)`) is a named subquery; it makes multi-step queries readable.
- `EXISTS` stops at the first match; `IN` compares against a whole list.
- Window functions keep every row; GROUP BY collapses them. `PARTITION BY` restarts the calculation for each group.
- `ROW_NUMBER` gives unique numbers; `RANK` gives ties the same number and skips the next.
- "Top N per group" pattern: rank in a CTE, then filter `WHERE rn = 1` outside.

## Day 5: Data cleaning
- Order that worked: trim, normalise case, turn blanks into NULL (`NULLIF`), cast types, then de-duplicate.
- `COALESCE` fills NULLs with a default.
- Never cast text to a number or date without checking first. One bad value ("N/A", "2026-13-45") breaks the whole query, so use `CASE` with a regex and return NULL for junk.
- De-duplicate with `ROW_NUMBER() OVER (PARTITION BY ...)` and delete where `rn > 1`.
- Result: 8 raw rows became 7 clean rows, with 1 bad amount, 1 bad date and 1 missing county flagged.
- `DATE_TRUNC('month', ...)` is the easiest way to group by month.

## Day 6: CSV import and analysis
- Load into an all-text staging table first, then clean into a typed table. Loading straight into typed columns fails on the first bad value.
- `\copy ... FROM STDIN` reads the CSV from my machine, so no Docker volume mount is needed.
- The first import failed because pasting the shell command had left stray text in the CSV (an `EOF` line, then a duplicate header). Lesson: check the file with `wc -l`, `head` and `tail` before loading, and expect `COPY 26`.
- Cleaned: trimmed names, regex-checked numbers, turned "n/a" and blanks into NULL, converted "YYYY-MM" text to dates, removed a duplicate. Result: 25 rows, 2 missing rainfall values.
- Joining two datasets needs a shared key; here it was county plus month.
- All four counties had their wettest month in April.
- In Kisumu, April had 2 floods and no claims, then May had 42,000 in claims, which suggests a filing delay after rain.

## Day 7: Indexes, EXPLAIN and transactions
- `EXPLAIN ANALYZE` runs the query and shows the real plan and timing. Seq Scan reads the whole table; Index and Bitmap scans use an index.
- `farm_id` lookup on 200,000 rows: Seq Scan at 6.9 ms, then Bitmap Index Scan at 0.25 ms after adding an index (about 27x faster).
- Composite index on `(status, filed_on)` cut a two-column filter from 11.6 ms to 3.8 ms. It works left to right, so a filter on the second column alone doesn't use it as well.
- Wrapping a column in a function (`UPPER(status)`) stopped the index being used (23.8 ms).
- Partial index on pending claims was the fastest and smallest (0.13 ms).
- Indexes speed up reads but cost disk space and slow writes, so I shouldn't index everything.
- `BEGIN ... ROLLBACK` tests a change safely; `COMMIT` makes it permanent.
- `DROP TABLE` failed on rerun because a materialized view depended on it; `DROP ... CASCADE` fixed it.

## Day 8: Final report
- Wrapped the claims, farms and farmers join in a view so every report query starts from one clean source.
- Compared claims to rainfall with LAG on flood events to test the filing delay.
- Data quality checks (orphans, missing months, unmatched counties) belong in the final report, not just the cleaning step.
- Headline numbers: 12 claims, 228,500 claimed, 137,500 approved, 50.0% approval rate.
- Nakuru had the highest claim value despite zero floods, so my flood hypothesis doesn't explain every county.

## Day 9: Reproducibility
- Wrote `run_all.sh`: it wipes the database, rebuilds everything in order, loads the CSV and prints row counts (7 farmers, 9 farms, 12 claims, 25 rainfall rows).
- First runs failed because `07_performance.sql` didn't exist yet, and the script stops at the first error (`ON_ERROR_STOP`). A missing file is an error too.
- A script only counts as finished if it works from a clean start.
- `run_all.sh` has to live in the project root, not in `sql/`, because it uses paths like `sql/...` and `data/...`.

## Git and GitHub troubleshooting
- Pushing failed with "Repository not found" because the repo is private and the terminal was signed in as a different GitHub account. Fixed by logging in as the right account with the GitHub CLI.
- A commit message with an unclosed quote leaves the shell waiting for input; Ctrl+C cancels it.
- Run multi-line commands one at a time; pasted line continuations can get split.