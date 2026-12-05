@echo off
cd /d %~dp0
setlocal

REM ============================================================
REM  T-ERP launcher
REM  - create desktop shortcut on first run
REM  - check GitHub update (cold start only)
REM  - start MariaDB (init database on first run)
REM  - start backend hidden, then open browser
REM ============================================================

REM 1) Desktop shortcut (with T icon)
set "SHORTCUT=%USERPROFILE%\Desktop\T-ERP.lnk"
if not exist "%SHORTCUT%" powershell -NoProfile -WindowStyle Hidden -Command "$ws=New-Object -ComObject WScript.Shell; $s=$ws.CreateShortcut('%SHORTCUT%'); $s.TargetPath='%~dp0T-ERP.bat'; $s.WorkingDirectory='%~dp0'; $s.IconLocation='%~dp0T.ico,0'; $s.Description='TseERP'; $s.Save()"

REM 2) Backend already running -> just open browser
netstat -ano | findstr ":6188" | findstr "LISTENING" >nul 2>&1
if not errorlevel 1 goto openBrowser

REM 3) Check GitHub for updates (silently skipped when offline)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0check-update.ps1"

REM 4) Apply a staged backend update while the old process is stopped.
if exist "%~dp0tse-erp.new.exe" (
  move /y "%~dp0tse-erp.exe" "%~dp0tse-erp.old.exe" >nul 2>&1
  move /y "%~dp0tse-erp.new.exe" "%~dp0tse-erp.exe" >nul 2>&1
)

REM 5) Database already running -> go start backend
netstat -ano | findstr ":3306" | findstr "LISTENING" >nul 2>&1
if not errorlevel 1 goto startBackend

REM 5a) First run: initialize database directory
if exist "%~dp0data\mysql\ibdata1" goto startDB
echo Initializing database, please wait (first run only)...
if not exist "%~dp0data\mysql" mkdir "%~dp0data\mysql"
"%~dp0mariadb\bin\mysql_install_db.exe" --datadir="%~dp0data\mysql" --password=123456 --port=3306 >nul 2>&1

:startDB
echo Starting database...
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath '%~dp0mariadb\bin\mysqld.exe' -ArgumentList '--datadir=%~dp0data\mysql','--port=3306','--bind-address=127.0.0.1','--expire-logs-days=3' -WindowStyle Hidden"
set /a DBN=0
:dbwait
ping -n 2 127.0.0.1 >nul
netstat -ano | findstr ":3306" | findstr "LISTENING" >nul 2>&1
if not errorlevel 1 goto dbready
set /a DBN+=1
if %DBN% lss 40 goto dbwait
:dbready
"%~dp0mariadb\bin\mysql.exe" -u root -p123456 -h 127.0.0.1 -P 3306 -e "CREATE DATABASE IF NOT EXISTS pisa CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;" >nul 2>&1

:startBackend
if not exist "%~dp0logs" mkdir "%~dp0logs"
if exist "%~dp0logs\access.log" move /y "%~dp0logs\access.log" "%~dp0logs\access.old.log" >nul 2>&1
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath '%~dp0tse-erp.exe' -WorkingDirectory '%~dp0' -WindowStyle Hidden -RedirectStandardOutput '%~dp0logs\access.log' -RedirectStandardError '%~dp0logs\stderr.log'"
set /a WAIT=0
:waitloop
ping -n 2 127.0.0.1 >nul
netstat -ano | findstr ":6188" | findstr "LISTENING" >nul 2>&1
if not errorlevel 1 goto openBrowser
set /a WAIT+=1
if %WAIT% lss 40 goto waitloop

:openBrowser
start "" http://127.0.0.1:6188
exit /b 0
