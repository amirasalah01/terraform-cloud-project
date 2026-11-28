#!/usr/bin/env bash
# Vérifie que la base RDS n'est pas joignable depuis Internet.
set -uo pipefail
ENV="${1:-dev}"
DIR="$(cd "$(dirname "$0")/.." && pwd)/environments/$ENV"
DB_HOST="$(terraform -chdir="$DIR" output -raw db_endpoint | cut -d: -f1)"
echo "Résolution DNS de $DB_HOST :"; nslookup "$DB_HOST" | tail -n 3
echo "Tentative de connexion TCP 3306 depuis Internet (timeout 5 s) :"
if timeout 5 bash -c "</dev/tcp/$DB_HOST/3306" 2>/dev/null; then
  echo "ECHEC : port ouvert"; exit 1
else
  echo "OK : connexion refusée / injoignable (IP privée, aucune route Internet)"
fi
