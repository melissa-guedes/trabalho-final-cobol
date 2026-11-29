@echo off
setlocal

set "COBDIR=C:\Program Files (x86)\OpenCobolIDE\GnuCOBOL"
for %%I in ("%COBDIR%") do set "COBDIR=%%~sI"

set "PATH=%COBDIR%\bin;%PATH%"
set "COB_CONFIG_DIR=%COBDIR%\config"
set "COB_COPY_DIR=%COBDIR%\copy"
set "COB_CFLAGS=-I%COBDIR%\include"
set "COB_LDFLAGS=-L%COBDIR%\lib"

cobc -x -o produtos.exe PRODUTOS.cbl
if errorlevel 1 goto erro

echo.
echo Compilado com sucesso. Execute: executar.bat
goto fim

:erro
echo.
echo ERRO na compilacao. Veja as mensagens acima.

:fim
endlocal
