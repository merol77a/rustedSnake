# MSSQL Express dla bazy WAPRO

Zestaw do postawienia darmowego SQL Server 2022 Express i odtworzenia na nim
backupu z WAPRO (Mag / Fakir / Gang / Best).

## Co tu jest

| plik | do czego |
|---|---|
| `install-mssql-express.sh` | instalacja natywna na Ubuntu / WSL2 (jak na serwerze) |
| `docker-compose.yml` | ta sama baza w kontenerze - najszybsza droga na laptopie |
| `mssql-start.sh` | start silnika tam, gdzie nie ma systemd (kontener, WSL bez systemd) |
| `restore-wapro.sh` | odtworzenie `.bak` - sam wykrywa pliki logiczne i podmienia sciezki |

## Wariant A: Docker (zalecany na wlasnym kompie)

```bash
cd tools/mssql
docker compose up -d

# backup laduje w ./backup, kontener widzi go jako /var/opt/mssql/backup
cp /sciezka/do/WAPRO.bak ./backup/

# skrypt odtwarzajacy wrzucamy do kontenera i odpalamy w srodku
docker cp restore-wapro.sh wapro-mssql:/tmp/restore-wapro.sh
docker compose exec mssql bash -lc \
  "MSSQL_SA_PASSWORD='Wapro#2026!Sql' bash /tmp/restore-wapro.sh \
   /var/opt/mssql/backup/WAPRO.bak NAZWA_BAZY"
```

## Wariant B: instalacja natywna (Ubuntu / WSL2)

```bash
sudo ./install-mssql-express.sh
sudo systemctl start mssql-server      # lub: sudo mssql-start (bez systemd)
```

## Odtworzenie backupu WAPRO

```bash
export MSSQL_SA_PASSWORD='Wapro#2026!Sql'
./restore-wapro.sh /var/opt/mssql/backup/WAPRO.bak NAZWA_BAZY
```

Skrypt sam:
1. czyta `RESTORE FILELISTONLY` (radzi sobie z windowsowymi sciezkami `D:\...`),
2. generuje klauzule `MOVE` na linuksowe sciezki,
3. odtwarza baze, ustawia `COMPATIBILITY_LEVEL 160` i model `SIMPLE`,
4. odpala `DBCC CHECKDB ... PHYSICAL_ONLY` i liczy tabele.

## Czym sie laczyc

- **sqlcmd** - juz jest: `sqlcmd -S localhost -U sa -P 'Wapro#2026!Sql' -C`
  (`-C` = zaufaj certyfikatowi self-signed; bez tego dostaniesz blad TLS)
- **Azure Data Studio / VS Code + rozszerzenie MSSQL** - GUI, dziala wszedzie
- **SSMS** - Windows, laczy sie po `localhost,1433`
- **DBeaver** - jesli wolisz jedno narzedzie do wszystkiego

Connection string do aplikacji (C#, `Microsoft.Data.SqlClient`):

```
Server=localhost,1433;Database=NAZWA_BAZY;User Id=sa;Password=Wapro#2026!Sql;TrustServerCertificate=True;Encrypt=True;
```

## Ograniczenia Express - warto wiedziec przed startem

- **10 GB na baze danych.** Wieksza baza WAPRO sie nie odtworzy. Jesli
  nie starczy - `Developer Edition` jest darmowa do celow nieprodukcyjnych
  i nie ma tego limitu (`MSSQL_PID=Developer`).
- Bufor pamieci ~1,4 GB, max 4 rdzenie / 1 socket.
- **Brak SQL Server Agent** - harmonogramy zadan z produkcji nie pojada.
- **Brak kompresji backupow** przy `BACKUP`. Odtwarzanie backupu
  skompresowanego (np. z wersji Standard) dziala bez problemu.

## Uwagi specyficzne dla WAPRO

- Instancja stawiana jest z kolacja **`Polish_CI_AS`** - taka ma produkcja
  WAPRO. Zla kolacja = krzaki w nazwach i dziwne sortowanie.
- `RESTORE` na nowszej wersji silnika to **operacja jednokierunkowa**. Bazy
  odtworzonej na 2022 nie wgrasz z powrotem na 2019. Do zabaw analitycznych
  bez znaczenia, do produkcji - pamietaj.
- Aplikacja WAPRO to klient Windows. Tutaj masz sam silnik i dane - do
  zapytan, raportow i integracji, nie do uruchomienia programu.
