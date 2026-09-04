#!/usr/bin/env bash
# Uruchamia SQL Server bez systemd (kontenery, WSL bez systemd).
set -euo pipefail
PIDFILE=/var/run/mssql.pid
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
  echo "SQL Server juz dziala (pid $(cat "$PIDFILE"))"; exit 0
fi
mkdir -p /var/opt/mssql/log
setsid su mssql -s /bin/bash -c '/opt/mssql/bin/sqlservr' >> /var/opt/mssql/log/stdout.log 2>&1 &
echo $! > "$PIDFILE"
for _ in $(seq 1 60); do
  grep -q "ready for client connections" /var/opt/mssql/log/stdout.log 2>/dev/null && {
    echo "SQL Server gotowy (pid $(cat "$PIDFILE"))"; exit 0; }
  sleep 1
done
echo "Nie doczekalem sie startu - sprawdz /var/opt/mssql/log/errorlog" >&2; exit 1
