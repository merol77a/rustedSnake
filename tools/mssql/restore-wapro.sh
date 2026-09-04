#!/usr/bin/env bash
# Odtwarza baze WAPRO z pliku .bak na lokalnej instancji MSSQL.
# Sam wykrywa pliki logiczne w backupie i generuje klauzule MOVE,
# wiec dziala tez dla backupow zrobionych na Windows (inne sciezki D:\...).
#
#   ./restore-wapro.sh /sciezka/do/backup.bak [NAZWA_BAZY]
set -euo pipefail

BAK="${1:?Podaj sciezke do pliku .bak}"
DB="${2:-}"
SRV="${MSSQL_HOST:-localhost}"
SA_PASS="${MSSQL_SA_PASSWORD:?Ustaw MSSQL_SA_PASSWORD}"
DATA_DIR="${MSSQL_DATA_DIR:-/var/opt/mssql/data}"
SQLCMD="${SQLCMD:-/opt/mssql-tools18/bin/sqlcmd}"

q() { "$SQLCMD" -S "$SRV" -U sa -P "$SA_PASS" -C -b -h -1 -W -s'|' "$@"; }

[ -r "$BAK" ] || { echo "Nie moge odczytac $BAK" >&2; exit 1; }

# Logiczne nazwy plikow + ich typ (D = dane, L = log, F = filestream).
# RESTORE FILELISTONLY nie da sie uzyc w podzapytaniu, wiec przez tabele tymczasowa.
mapfile -t FILES < <(q -Q "SET NOCOUNT ON;
CREATE TABLE #fl (
  LogicalName nvarchar(128), PhysicalName nvarchar(260), Type char(1),
  FileGroupName nvarchar(128), Size numeric(20,0), MaxSize numeric(20,0),
  FileId bigint, CreateLSN numeric(25,0), DropLSN numeric(25,0), UniqueId uniqueidentifier,
  ReadOnlyLSN numeric(25,0), ReadWriteLSN numeric(25,0), BackupSizeInBytes bigint,
  SourceBlockSize int, FileGroupId int, LogGroupGUID uniqueidentifier,
  DifferentialBaseLSN numeric(25,0), DifferentialBaseGUID uniqueidentifier,
  IsReadOnly bit, IsPresent bit, TDEThumbprint varbinary(32),
  SnapshotUrl nvarchar(360)
);
INSERT INTO #fl EXEC('RESTORE FILELISTONLY FROM DISK = N''$BAK''');
SELECT LogicalName + '~' + Type FROM #fl ORDER BY FileId;" | tr -d '\r')

[ "${#FILES[@]}" -gt 0 ] || { echo "Nie udalo sie odczytac listy plikow z backupu" >&2; exit 1; }

# Nazwa bazy: z argumentu albo z nazwy pierwszego pliku danych
if [ -z "$DB" ]; then
  DB="$(echo "${FILES[0]}" | cut -d'~' -f1)"
  echo ">>> Nazwa bazy nie podana, uzywam '$DB'"
fi

MOVES=""
for entry in "${FILES[@]}"; do
  [ -n "$entry" ] || continue
  name="$(echo "$entry" | cut -d'~' -f1 | sed 's/[[:space:]]*$//')"
  type="$(echo "$entry" | cut -d'~' -f2 | tr -d '[:space:]')"
  case "$type" in
    L) ext="ldf" ;;
    D) ext="mdf" ;;
    *) ext="ndf" ;;
  esac
  safe="$(printf '%s' "$name" | tr -c 'A-Za-z0-9_.-' '_')"
  MOVES="$MOVES,
  MOVE N'$name' TO N'$DATA_DIR/${DB}_${safe}.${ext}'"
done

echo ">>> Pliki w backupie:"
printf '    %s\n' "${FILES[@]}"

echo ">>> Odtwarzam baze [$DB]..."
q -Q "RESTORE DATABASE [$DB] FROM DISK = N'$BAK' WITH REPLACE, RECOVERY${MOVES};"

echo ">>> Podnosze poziom zgodnosci i sprawdzam spojnosc..."
q -Q "ALTER DATABASE [$DB] SET COMPATIBILITY_LEVEL = 160;
      ALTER DATABASE [$DB] SET RECOVERY SIMPLE;
      DBCC CHECKDB([$DB]) WITH NO_INFOMSGS, PHYSICAL_ONLY;" || \
      echo "!!! DBCC zglosil uwagi - patrz wyzej"

echo ">>> Gotowe. Tabele w bazie:"
q -Q "SET NOCOUNT ON; SELECT COUNT(*) AS liczba_tabel FROM [$DB].sys.tables;"
