#!/bin/sh
set -x

export GOMEMLIMIT=128MiB
export GOGC=20

# Restore DB from the PRIMARY backup when the local DB is missing
if [ ! -s /app/pb_data/data.db ]; then
  echo "[secondary-startup] Restoring DB from PRIMARY backup..."
  litestream restore -config /app/litestream-restore.yml -if-db-not-exists \
    -o /app/pb_data/data.db /app/pb_data/data.db || true
fi

# Supervisor loop — replicate ONLY to the secondary bucket
(
  while true; do
    echo "[secondary-supervisor] Starting Litestream replicate..."
    litestream replicate -config /app/litestream.yml
    echo "[secondary-supervisor] Litestream exited. Restarting in 5s..."
    sleep 5
  done
) &

export PORT=${PORT:-8080}
echo "[secondary-startup] Starting PocketBase on $PORT"
exec ./pocketbase serve --http=0.0.0.0:${PORT}
