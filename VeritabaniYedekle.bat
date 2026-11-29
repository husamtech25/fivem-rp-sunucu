@echo off
rem ============================================================
rem  Endcore RP - veritabani yedegi
rem  SunucuyuBaslat.bat her acilista bunu calistirir.
rem  Elle de cift tiklayip calistirabilirsin.
rem  Yedekler: C:\FXServer\yedekler\veritabani  (14 gunden eskiler silinir)
rem ============================================================
setlocal
set "DUMP=C:\Program Files\MariaDB 13.1\bin\mariadb-dump.exe"
set "KLASOR=C:\FXServer\yedekler\veritabani"
set "DB=Qbox_0969A6"

if not exist "%KLASOR%" mkdir "%KLASOR%"
for /f %%t in ('powershell -NoProfile -Command "Get-Date -Format yyyy-MM-dd_HH-mm"') do set "ZAMAN=%%t"
set "DOSYA=%KLASOR%\%DB%_%ZAMAN%.sql"

echo Veritabani yedekleniyor: %DOSYA%
"%DUMP%" -u root --single-transaction --routines --events --default-character-set=utf8mb4 --databases %DB% > "%DOSYA%"
if errorlevel 1 (
    echo [HATA] Yedek alinamadi! MariaDB calisiyor mu?
    del "%DOSYA%" 2>nul
) else (
    echo Yedek tamam.
)

rem 14 gunden eski yedekleri sil
forfiles /p "%KLASOR%" /m *.sql /d -14 /c "cmd /c del @path" 2>nul

endlocal
