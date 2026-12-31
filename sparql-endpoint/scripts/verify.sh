#!/bin/bash
# 公開範囲が意図どおりかを確認する。引数は Virtuoso の URL
set -euo pipefail
base="$1"

fail() { echo "verify failed: $1" >&2; exit 1; }

sparql() {
  curl -sS -m 30 -G "$base/sparql" --data-urlencode "query=$1" --data-urlencode "format=text/csv"
}

status() { curl -sS -m 30 -o /dev/null -w '%{http_code}' "$base$1"; }

count=$(sparql 'SELECT (COUNT(*) AS ?c) WHERE { ?s a <https://vlueprint.org/schema/VirtualBeing> }' | tail -n 1)
[[ "$count" =~ ^[1-9][0-9]*$ ]] || fail "no data loaded: $count"

# 外部アクセスとファイル参照の関数が、匿名の SPARQL から使えないこと
for expr in "bif:http_get('$base/')" "<bif:http_get>('$base/')" \
  "bif:http_client('$base/')" "bif:file_to_string('/etc/passwd')" "bif:system('id')"; do
  sparql "SELECT ($expr AS ?x) WHERE {}" | grep -q 'cannot be used in text of SPARQL query' \
    || fail "$expr is not blocked"
done

# /sparql 以外は公開しない
for path in /conductor/ /DAV/ /DAV/home/ /admin/ /SOAP/ /XMLA /URIQA/ /uriqa/ /bank /rdf_net /proxy /graphql /sparql-auth /sparql-graph-crud /sparql-graph-crud-auth; do
  [ "$(status "$path")" = 404 ] || fail "$path is exposed ($(status "$path"))"
done
[ "$(status /sparql)" = 200 ] || fail "/sparql is not available"
echo "verify ok ($count virtual beings)"
