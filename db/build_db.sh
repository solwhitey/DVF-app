#!/bin/bash
# Script de création de la base de donnees PostgreSQL
set -euo pipefail
DIR=$(echo $(dirname $0))
cd $DIR

month="12"
year_end="2025"
min_year=2014
max_year=2025

# La DGFiP ne publie que les 5 dernières années (fenêtre glissante, art. L112 A
# du LPF). Les millésimes plus anciens sont retirés de files.data.gouv.fr au fur
# et à mesure. On reprend donc 2014→2020 sur le miroir OpenDataArchives, qui
# conserve le millésime 2021-04 : même pipeline Etalab, même schéma à 40
# colonnes, données déjà géolocalisées.
first_latest_year=2021
LATEST_BASE="https://files.data.gouv.fr/geo-dvf/latest/csv"
ARCHIVE_BASE="https://files.opendatarchives.fr/cadastre.data.gouv.fr/data/etalab-dvf/2021-04/csv"

sudo -u postgres psql -c "DROP DATABASE IF EXISTS dvf_${year_end}${month};"
sudo -u postgres psql -c "CREATE DATABASE dvf_${year_end}${month};"
sudo -u postgres psql -c "ALTER DATABASE dvf_${year_end}${month} SET datestyle TO ""ISO, DMY"";"
sudo -u postgres psql -d dvf_${year_end}${month} -f "create_table.sql"

# Chargement des données sur le serveur
DATADIR="data"
mkdir -p $DATADIR

for ((YEAR = $min_year ; YEAR <= $max_year ; YEAR++));
do
  if (( YEAR >= first_latest_year )); then
    SOURCE="$LATEST_BASE/$YEAR/full.csv.gz"
  else
    SOURCE="$ARCHIVE_BASE/$YEAR/full.csv.gz"
  fi
  [ ! -f $DATADIR/full_$YEAR.csv ] && [ ! -f $DATADIR/full_$YEAR.csv.gz ] && \
    wget --tries=3 -O $DATADIR/full_$YEAR.csv.gz "$SOURCE"
done

find $DATADIR -name '*.gz' -exec gunzip -f '{}' \;

#Chargement des données dans postgres
DATAPATH=$( cd $DATADIR ; pwd -P )
for ((YEAR = $min_year ; YEAR <= $max_year ; YEAR++));
do
  sudo -u postgres psql -d dvf_$year_end$month -c "COPY dvf FROM '$DATAPATH/full_$YEAR.csv' delimiter ',' csv header encoding 'UTF8';"
done

# Ajout d'une colonne et d'index - Assez long
sudo -u postgres psql -d dvf_$year_end$month -f "alter_table.sql"
