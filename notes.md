docker compose exec -T db psql -U divine -d workbook < sql/02_schema.sql
DROP TABLE
DROP TABLE
NOTICE:  table "claims" does not exist, skipping
NOTICE:  table "farms" does not exist, skipping
DROP TABLE
NOTICE:  table "farmers" does not exist, skipping
CREATE TABLE
CREATE TABLE
CREATE TABLE
CREATE INDEX
CREATE INDEX
Divines-MacBook-Pro:p4-sql-workbook divinefym$ docker compose exec -T db psql -U divine -d workbook < sql/02_seed.sql
INSERT 0 5
INSERT 0 8
INSERT 0 12
Divines-MacBook-Pro:p4-sql-workbook divinefym$ docker compose exec -T db psql -U divine -d workbook < sql/02_break_it.sql
ERROR:  insert or update on table "farms" violates foreign key constraint "farms_farmer_id_fkey"
DETAIL:  Key (farmer_id)=(999) is not present in table "farmers".
ERROR:  new row for relation "farms" violates check constraint "farms_size_acres_check"
DETAIL:  Failing row contains (10, 1, Maize, -5.00).
ERROR:  duplicate key value violates unique constraint "farmers_email_key"
DETAIL:  Key (email)=(wanjiru@example.com) already exists.
ERROR:  new row for relation "claims" violates check constraint "claims_status_check"
DETAIL:  Failing row contains (13, 1, 1000.00, maybe, 2026-12-07).
ERROR:  update or delete on table "farmers" violates foreign key constraint "farms_farmer_id_fkey" on table "farms"
DETAIL:  Key (id)=(1) is still referenced from table "farms".
Divines-MacBook-Pro:p4-sql-workbook divinefym$ docker compose exec -T db psql -U divine -d workbook < sql/02_alter.sql
ALTER TABLE
ALTER TABLE
ALTER TABLE
ALTER TABLE