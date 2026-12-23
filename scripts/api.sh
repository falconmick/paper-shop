#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
# Worktrees may have identical directory names. Use their full paths to isolate Compose.
id=$(pwd -P | sha256sum | cut -c1-16)
project="paper-shop-$id"
compose=(docker compose -p "$project" -f compose.yaml)

portless() {
  PORTLESS_PREFIX='' PORTLESS_PORT=1355 PORTLESS_HTTPS=0 PORTLESS_UNPRIVILEGED=1 \
    npx --yes portless@0.19.0 "$@"
}

database_url() {
  echo "postgresql://paper_shop:local_dev@$("${compose[@]}" port postgres 5432)/paper_shop"
}

case "${1:-}" in
  start)
    "${compose[@]}" up -d --wait --wait-timeout 90 postgres
    # Republish the current sources without recreating the database.
    "${compose[@]}" up -d --no-deps --force-recreate --wait --wait-timeout 90 api
    address=$("${compose[@]}" port api 8080)
    if portless proxy start && portless alias "$project" "${address##*:}"; then
      echo "http://$project.localhost:1355/"
    else
      echo "Portless unavailable. Use the direct API address below." >&2
    fi
    database_url
    echo "http://$address/"
    ;;
  db-url) database_url ;;
  psql) shift; "${compose[@]}" exec postgres psql -U paper_shop -d paper_shop "$@" ;;
  stop)
    portless alias --remove "$project" || echo "Could not remove Portless alias for $project" >&2
    "${compose[@]}" down
    ;;
  *) echo "Usage: bash scripts/api.sh start|stop|db-url|psql" >&2; exit 2 ;;
esac
