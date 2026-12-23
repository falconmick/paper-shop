#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
# Worktrees may have identical directory names. Use their full paths to isolate Compose.
id=$(pwd -P | sha256sum | cut -c1-16)
project="paper-shop-$id"
if [[ ${1:-} == test ]]; then
  # Never remove the persistent worktree database, even if tests overlap.
  project="$project-test-$(cut -c1-12 /proc/sys/kernel/random/uuid)"
  unset PAPER_SHOP_API_BIND
fi
compose=(docker compose -p "$project" -f compose.yaml)

portless() {
  PORTLESS_PREFIX='' PORTLESS_PORT=1355 PORTLESS_HTTPS=0 PORTLESS_UNPRIVILEGED=1 \
    npx --yes portless@0.19.0 "$@"
}

database_url() {
  echo "postgresql://paper_shop:local_dev@$1/paper_shop"
}

stop_stack() {
  "${compose[@]}" down "$@"
  portless alias --remove "$project" || echo "Could not remove Portless alias for $project" >&2
}

case "${1:-}" in
  start|test)
    if [[ $1 == test ]]; then
      trap 'stop_stack --volumes' EXIT
      trap 'exit 130' INT
      trap 'exit 143' TERM
      trap 'exit 129' HUP
    fi
    "${compose[@]}" up -d --wait --wait-timeout 90 postgres
    # Republish the current sources without recreating the database.
    "${compose[@]}" up -d --no-deps --force-recreate --wait --wait-timeout 90 api
    address=$("${compose[@]}" port api 8080)
    API_URL="http://$address"
    if portless proxy start && portless alias "$project" "${address##*:}"; then
      API_URL="http://$project.localhost:1355"
      echo "$API_URL/"
    else
      echo "Portless unavailable. Use the direct API address below." >&2
    fi
    postgres_address=$("${compose[@]}" port postgres 5432)
    DATABASE_URL=$(database_url "$postgres_address")
    echo "$DATABASE_URL"
    echo "http://$address/"
    if [[ $1 == test ]]; then
      shift
      export API_URL DATABASE_URL
      # Alba starts the API in-process and needs an Npgsql connection string.
      export PAPER_SHOP_TEST_POSTGRES="Host=${postgres_address%:*};Port=${postgres_address##*:};Database=paper_shop;Username=paper_shop;Password=local_dev"
      curl -fsS "$API_URL/health/db"
      echo
      if (( $# )); then
        "$@"
      fi
    fi
    ;;
  db-url) database_url "$("${compose[@]}" port postgres 5432)" ;;
  psql) shift; "${compose[@]}" exec postgres psql -U paper_shop -d paper_shop "$@" ;;
  stop) stop_stack ;;
  *) echo "Usage: bash scripts/api.sh start|stop|db-url|psql|test [command ...]" >&2; exit 2 ;;
esac
