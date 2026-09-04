#!/usr/bin/env bash
# Instalacja MS SQL Server 2022 Express + narzedzi na Ubuntu (takze WSL2).
# Uruchom jako root:  sudo ./install-mssql-express.sh
#
# Zmienne (opcjonalne):
#   SA_PASSWORD  - haslo dla uzytkownika sa (domyslnie Wapro#2026!Sql)
#   COLLATION    - kolacja instancji (domyslnie Polish_CI_AS - tak ma WAPRO)
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Uruchom przez sudo." >&2; exit 1; }

SA_PASSWORD="${SA_PASSWORD:-Wapro#2026!Sql}"
COLLATION="${COLLATION:-Polish_CI_AS}"
. /etc/os-release

echo "==> [1/5] Repozytoria Microsoftu"
# Paczki mssql-server 2022 sa budowane pod jammy (22.04). Na noble (24.04) tez
# dzialaja, ale wymagaja doinstalowania starego OpenLDAP - patrz krok 3.
curl -sSL https://packages.microsoft.com/keys/microsoft.asc \
  | gpg --dearmor -o /usr/share/keyrings/microsoft-prod.gpg
KR="[arch=amd64,armhf,arm64 signed-by=/usr/share/keyrings/microsoft-prod.gpg]"
echo "deb $KR https://packages.microsoft.com/ubuntu/22.04/mssql-server-2022 jammy main" \
  > /etc/apt/sources.list.d/mssql-server-2022.list
echo "deb $KR https://packages.microsoft.com/ubuntu/22.04/prod jammy main" \
  > /etc/apt/sources.list.d/microsoft-prod.list
apt-get update -qq

echo "==> [2/5] Silnik bazy danych"
DEBIAN_FRONTEND=noninteractive apt-get install -y mssql-server

echo "==> [3/5] Brakujace biblioteki (Ubuntu 24.04+)"
# sqlservr linkuje sie z liblber-2.5/libldap-2.5, a noble ma juz 2.6.
# Nazwy plikow sa rozne, wiec biblioteki z jammy mozna polozyc obok - bez konfliktu.
if ! ldconfig -p | grep -q "liblber-2.5.so.0"; then
  TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
  DEB="$(curl -s http://archive.ubuntu.com/ubuntu/pool/main/o/openldap/ \
        | grep -oE 'libldap-2\.5-0_[^"]*_amd64\.deb' | sort -V | tail -1)"
  echo "    dociagam $DEB"
  curl -sSL -o "$TMP/ldap.deb" "http://archive.ubuntu.com/ubuntu/pool/main/o/openldap/$DEB"
  dpkg-deb -x "$TMP/ldap.deb" "$TMP/x"
  install -m 0644 "$TMP"/x/usr/lib/*/liblber-2.5.so.0.* /usr/lib/x86_64-linux-gnu/liblber-2.5.so.0
  install -m 0644 "$TMP"/x/usr/lib/*/libldap-2.5.so.0.* /usr/lib/x86_64-linux-gnu/libldap-2.5.so.0
  ldconfig
fi
ldd /opt/mssql/bin/sqlservr | grep -q "not found" && {
  echo "!!! Wciaz brakuje bibliotek:"; ldd /opt/mssql/bin/sqlservr | grep "not found"; exit 1; }

echo "==> [4/5] Konfiguracja instancji (Express, $COLLATION)"
# Uwaga: MSSQL_LCID (jezyk komunikatow) nie wspiera polskiego - nie ustawiamy.
chown -R mssql:mssql /var/opt/mssql
ACCEPT_EULA=Y MSSQL_PID=Express MSSQL_SA_PASSWORD="$SA_PASSWORD" MSSQL_COLLATION="$COLLATION" \
  /opt/mssql/bin/mssql-conf -n setup || true   # start przez systemd moze nie wyjsc w kontenerze

echo "==> [5/5] Narzedzia klienckie (sqlcmd, bcp)"
DEBIAN_FRONTEND=noninteractive ACCEPT_EULA=Y apt-get install -y mssql-tools18 unixodbc-dev sqlcmd
echo 'export PATH="$PATH:/opt/mssql-tools18/bin"' > /etc/profile.d/mssql-tools.sh

mkdir -p /var/opt/mssql/backup && chown mssql:mssql /var/opt/mssql/backup

install -m 0755 "$(dirname "$0")/mssql-start.sh" /usr/local/bin/mssql-start 2>/dev/null || true

cat <<EOF

=========================================================
 Gotowe. SQL Server 2022 Express, kolacja $COLLATION.

 Start:
   systemctl start mssql-server        # normalny system
   sudo mssql-start                    # kontener/WSL bez systemd

 Polaczenie:
   sqlcmd -S localhost -U sa -P '$SA_PASSWORD' -C

 Backupy wrzucaj do: /var/opt/mssql/backup
=========================================================
EOF
