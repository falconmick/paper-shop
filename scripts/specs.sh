#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Bobcat launches the built test executable. The sandbox SDK is outside /usr/share.
export DOTNET_ROOT="${DOTNET_ROOT:-$(dirname "$(readlink -f "$(command -v dotnet)")")}"
specs=src/backend/PaperShop.Specs
api=src/backend/PaperShop.Api
reports="$PWD/artifacts/bobcat"
action=${1:-run}
if (( $# )); then shift; fi

dotnet tool restore
case "$action" in
  preview) exec dotnet bobcat preview "$specs" "$@" ;;
  run|live|model|ui) ;;
  *) echo "Usage: bash scripts/specs.sh [preview|run|model|ui|live] [options ...]" >&2; exit 2 ;;
esac

dotnet build "$specs"
if [[ $action == ui ]]; then
  exec dotnet bobcat ui --no-browser --specs "$specs" "$@"
fi

# Model inspection builds the host without starting it or opening a connection.
inspect_model() {
  ConnectionStrings__Postgres=Host=localhost dotnet run --no-build --no-launch-profile --project "$api" -- "$@"
}

if [[ $action == model ]]; then
  assembly=$(dotnet msbuild "$specs" -getProperty:TargetPath)
  inspect_model describe-event-model --specs "$assembly" "$@"
  exit
fi

mkdir -p "$reports"
if [[ $action == live ]]; then
  export BOBCAT_MONITOR_URL="${BOBCAT_MONITOR_URL:-http://localhost:5525}"
  inspect_model event-model --json "$reports/event-model.json"
  # Bobcat.Console 1.5.2 embeds JasperFx.Events 3.25. It cannot parse the newer
  # ViewLifecycle provenance key. Keep the lifecycle and the original export intact.
  jq 'del(.slices[].claimedBy.ViewLifecycle)' "$reports/event-model.json" |
    curl --fail-with-body -sS -X PUT -H 'Content-Type: application/json' \
      --data-binary @- "$BOBCAT_MONITOR_URL/api/event-model"
fi

exec bash scripts/api.sh test dotnet bobcat run "$specs" --no-build \
  --html "$reports/results.html" --docs "$reports/docs" "$@"
