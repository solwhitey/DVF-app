#!/bin/bash
# Construit la base DVF complète (2014→2025) dans le PostgreSQL de docker-compose.
# Équivalent de build_db.sh, mais sans dépendance à un PostgreSQL système ni à sudo.
#
#   ./db/load_local.sh            # télécharge ce qui manque puis charge
#   SKIP_DOWNLOAD=1 ./db/load_local.sh   # se contente des CSV déjà présents
set -euo pipefail
cd "$(dirname "$0")/.."

min_year=${MIN_YEAR:-2014}
max_year=${MAX_YEAR:-2025}
first_latest_year=2021

LATEST_BASE="https://files.data.gouv.fr/geo-dvf/latest/csv"
ARCHIVE_BASE="https://files.opendatarchives.fr/cadastre.data.gouv.fr/data/etalab-dvf/2021-04/csv"

DATADIR="db/data"
mkdir -p "$DATADIR"

for ((YEAR = min_year ; YEAR <= max_year ; YEAR++)); do
  target="$DATADIR/full_$YEAR.csv"
  [ -f "$target" ] && { echo "== $YEAR déjà présent"; continue; }
  [ "${SKIP_DOWNLOAD:-0}" = "1" ] && { echo "!! $YEAR manquant, ignoré"; continue; }

  if (( YEAR >= first_latest_year )); then
    source_url="$LATEST_BASE/$YEAR/full.csv.gz"
  else
    source_url="$ARCHIVE_BASE/$YEAR/full.csv.gz"
  fi
  echo "== téléchargement $YEAR depuis $source_url"
  curl -sSL --retry 3 -o "$target.gz" "$source_url"
  gunzip -f "$target.gz"
done

echo "== démarrage de PostgreSQL"
docker compose up -d db
until docker compose exec -T db pg_isready -U dvf -d dvf_full >/dev/null 2>&1; do sleep 2; done

psql_run() { docker compose exec -T db psql -v ON_ERROR_STOP=1 -U dvf -d dvf_full "$@"; }

echo "== création du schéma"
psql_run -c "DROP TABLE IF EXISTS dvf;"
psql_run -f /sql/create_table.sql

for ((YEAR = min_year ; YEAR <= max_year ; YEAR++)); do
  [ -f "$DATADIR/full_$YEAR.csv" ] || continue
  echo "== chargement $YEAR"
  psql_run -c "COPY dvf FROM '/data/full_$YEAR.csv' delimiter ',' csv header encoding 'UTF8';"
done

echo "== colonne dérivée et index (long)"
psql_run -f /sql/alter_table.sql

psql_run -c "SELECT count(*) AS lignes, count(DISTINCT id_mutation) AS mutations,
                    min(date_mutation) AS debut, max(date_mutation) AS fin FROM dvf;"
