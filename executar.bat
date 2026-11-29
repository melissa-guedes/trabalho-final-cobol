@echo off
setlocal

set "COBDIR=C:\Program Files (x86)\OpenCobolIDE\GnuCOBOL"
for %%I in ("%COBDIR%") do set "COBDIR=%%~sI"
set "PGBIN=C:\Program Files\PostgreSQL\19\bin"
for %%I in ("%PGBIN%") do set "PGBIN=%%~sI"

set "PATH=%COBDIR%\bin;%PGBIN%;%PATH%"
set "COB_CONFIG_DIR=%COBDIR%\config"
set "COB_COPY_DIR=%COBDIR%\copy"

produtos.exe
endlocal
