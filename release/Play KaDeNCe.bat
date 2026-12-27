@echo off
setlocal
title KaDeNCe
cd /d "%~dp0"
set "SUM=463e34a4c716c7ea7074e2afaf66caa8d5c127b2257e79ad70a3ec71dbc10e3a"
set "SYS=%SystemRoot%\System32"
if not exist "KaDeNCe\KaDeNCe.exe" goto build
if not exist "KaDeNCe\build.txt" goto build
"%SYS%\findstr.exe" /i /c:"%SUM%" "KaDeNCe\build.txt" >nul && goto play
:build
echo Putting KaDeNCe together. This happens once and takes a minute.
if not exist "KaDeNCe.zip.001" goto missing
copy /b KaDeNCe.zip.001+KaDeNCe.zip.002+KaDeNCe.zip.003+KaDeNCe.zip.004 KaDeNCe.zip >nul
if errorlevel 1 goto missing
echo Checking the parts...
"%SYS%\certutil.exe" -hashfile KaDeNCe.zip SHA256 | "%SYS%\findstr.exe" /i /c:"%SUM%" >nul
if errorlevel 1 goto damaged
echo Unpacking...
if not exist "KaDeNCe" mkdir "KaDeNCe"
"%SYS%\tar.exe" -xf KaDeNCe.zip -C KaDeNCe
if errorlevel 1 goto unpack
del KaDeNCe.zip
>"KaDeNCe\build.txt" echo %SUM%
:play
start "" /d "%~dp0KaDeNCe" "%~dp0KaDeNCe\KaDeNCe.exe"
exit /b 0
:missing
echo.
echo A part is missing, or the disk is full. Keep every KaDeNCe.zip part next to this file and leave 2 GB free.
goto stop
:damaged
del KaDeNCe.zip
echo.
echo A part did not download properly. Please download the repository again.
goto stop
:unpack
echo.
echo The files could not be unpacked. If KaDeNCe is running, close it and try again.
:stop
pause
exit /b 1
