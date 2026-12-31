#!/bin/bash
# イメージのビルド時に実行し、DB の作成・データの投入・公開範囲の制限を行う
set -euo pipefail
cd /data

HTTP_PORT=8890
GRAPH="${DEFAULT_GRAPH:-http://localhost:8890/DAV}"
# 管理者としてログインするのはこのスクリプトの中だけなので、使い捨てのパスワードを設定する
DBA_PASSWORD=$(openssl rand -hex 32)

ini() { inifile +inifile /data/virtuoso.ini +section "$1" +key "$2" +value "$3"; }

start_server() {
  virtuoso-t +configfile /data/virtuoso.ini +wait
}

stop_server() {
  local pid
  pid=$(sed -n 's/^VIRT_PID=//p' /data/virtuoso.lck)
  isql 1111 dba "$DBA_PASSWORD" exec="shutdown;" >/dev/null 2>&1 || true
  while kill -0 "$pid" 2>/dev/null; do sleep 0.2; done
}

# isql は SQL のエラーでも終了コード 0 を返すことがあるため、出力も確認する
run_sql() {
  local out
  out=$(isql 1111 dba "$DBA_PASSWORD" ERRORS=STDOUT < "$1")
  echo "$out"
  if grep -q '^\*\*\* Error' <<< "$out"; then
    echo "SQL failed: $1" >&2
    exit 1
  fi
}

echo "Creating virtuoso.ini..."
cp /opt/virtuoso-opensource/installer/virtuoso.ini.sample virtuoso.ini
for section in Database TempDatabase; do
  name=virtuoso
  if [ "$section" = TempDatabase ]; then name=virtuoso-temp; fi
  ini "$section" DatabaseFile "/data/$name.db"
  ini "$section" TransactionFile "/data/$name.trx"
done
ini Database ErrorLogFile /data/virtuoso.log
ini Database LockFile /data/virtuoso.lck
ini Database xa_persistent_file /data/virtuoso.pxa
# 管理画面などの VAD と、ベースイメージの静的ファイルは使わない
mkdir -p empty
ini Parameters VADInstallDir /data/empty/
ini Parameters DirsAllowed /data/toLoad
ini HTTPServer ServerRoot /data/empty
ini HTTPServer ServerPort "$HTTP_PORT"
ini SPARQL ResultSetMaxRows 10000
ini SPARQL MaxQueryCostEstimationTime 400
ini SPARQL MaxQueryExecutionTime 60

echo "Creating database..."
virtuoso-t +configfile /data/virtuoso.ini -f +checkpoint-only
virtuoso-t +configfile /data/virtuoso.ini -f +checkpoint-only \
  +pwdold dba +pwddba "$DBA_PASSWORD" +pwddav "$DBA_PASSWORD"

echo "Loading data..."
start_server
cat > /tmp/load.sql <<SQL
ld_dir('/data/toLoad', '*', '$GRAPH');
rdf_loader_run();
checkpoint;
SQL
run_sql /tmp/load.sql
run_sql /scripts/setup.sql

stop_server

# 実行時はデータの読み込みが不要なので、SQL からのファイル参照を許可しない
ini Parameters DirsAllowed /data/empty
rm -rf /tmp/load.sql /data/toLoad

# 起動時に作り直される設定もあるため、再起動した状態で確認する
echo "Verifying..."
start_server
bash /scripts/verify.sh "http://localhost:$HTTP_PORT"
stop_server
