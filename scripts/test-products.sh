#!/usr/bin/env bash
# Run with bash scripts/api.sh test bash scripts/test-products.sh
set -euo pipefail

port=${DATABASE_URL##*:}
postgres=$(docker ps --filter "publish=${port%/*}" --filter "label=com.docker.compose.service=postgres" -q)
query() {
  docker exec "$postgres" psql -U paper_shop -d paper_shop -Atc "$1"
}

body=$(mktemp)
trap 'rm -f "$body"' EXIT
post() {
  local status
  status=$(curl -sS -o "$body" -w '%{http_code}' --json "$1" "$API_URL/products")
  if [[ $status != "$2" ]]; then
    cat "$body" >&2
    echo "Expected $2, got $status" >&2
    exit 1
  fi
}

post '{}' 400
post '{"name":" ","description":" ","price":-1,"stock":-1}' 400
python3 -c 'import json,sys; assert set(json.load(open(sys.argv[1]))["errors"]) == {"name","description","price","stock"}' "$body"
post '{"name":"Paper","description":"A4","price":1,"stock":1.5}' 422
post '{"name":" Paper ","description":"A4","price":2.99,"stock":10}' 201
id=$(python3 - "$body" <<'PY'
import json, sys, uuid
listing = json.load(open(sys.argv[1]))
print(uuid.UUID(listing.pop("id")))
assert listing == dict(name="Paper", description="A4", price=2.99, stock=10)
PY
)
post "{\"id\":\"$id\",\"name\":\"Paper\",\"description\":\"Sample\",\"price\":0,\"stock\":0}" 201
[[ $(query "select count(*) from marten.mt_doc_productlisting") == 2 ]]
[[ $(query "select coalesce(data->>'Price', data->>'price') from marten.mt_doc_productlisting where id = '$id'") == 2.99 ]]
[[ $(query "select count(*) from marten.mt_events") == 2 ]]
[[ $(query "select count(distinct e.stream_id)
            from marten.mt_events e
            join marten.mt_doc_productlisting p on p.id = e.stream_id
            where e.version = 1 and e.type = 'product_listing_created'
              and p.data @> e.data") == 2 ]]
echo "Product creation checks passed"
