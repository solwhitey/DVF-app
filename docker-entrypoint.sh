#!/bin/sh
set -e

printf '%s\n%s\n%s\n%s\n' \
  "${PGUSER:-dvf}" "${PGPASSWORD:-dvf}" "${PGHOST:-db}" "${PGDATABASE:-dvf_full}" \
  > /app/config.csv

exec "$@"
