#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

PSQL="docker compose exec -T db psql -U divine -d workbook -v ON_ERROR_STOP=1"

echo ">> Resetting database"
docker compose down -v
docker compose up -d

echo ">> Waiting for Postgres"
until docker compose exec -T db psql -h 127.0.0.1 -U divine -d workbook -c "SELECT 1" >/dev/null 2>&1; do
  sleep 1
done

for f in sql/01_warmup.sql sql/02_schema.sql sql/02_seed.sql sql/02_alter.sql \
         sql/03_joins.sql sql/04_cte_window.sql sql/05_cleaning.sql sql/06_import.sql; do
  if [ -f "$f" ]; then echo ">> $f"; $PSQL < "$f" > /dev/null; fi
done

echo ">> Loading rainfall.csv"
$PSQL -c "\copy raw_rainfall FROM STDIN WITH (FORMAT csv, HEADER true)" < data/rainfall.csv

for f in sql/06_analysis.sql sql/07_performance.sql sql/08_final_report.sql; do
  echo ">> $f"; $PSQL < "$f" > /dev/null
done

echo ">> Done. Row counts:"
$PSQL -c "SELECT 'farmers' t, COUNT(*) FROM farmers UNION ALL SELECT 'farms', COUNT(*) FROM farms UNION ALL SELECT 'claims', COUNT(*) FROM claims UNION ALL SELECT 'rainfall', COUNT(*) FROM rainfall;"