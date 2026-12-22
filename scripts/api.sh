#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
# Worktrees may have identical directory names. Use their full paths to isolate Compose.
id=$(pwd -P | sha256sum | cut -c1-16)
compose=(docker compose -p "paper-shop-$id" -f compose.yaml)
case "${1:-}" in
  start)
    # Republish the current sources even when Compose sees no configuration change.
    "${compose[@]}" up -d --force-recreate --wait --wait-timeout 90
    echo "http://$("${compose[@]}" port api 8080)/"
    ;;
  stop) "${compose[@]}" down ;;
  *) echo "Usage: bash scripts/api.sh start|stop" >&2; exit 2 ;;
esac
