@echo off
setlocal
title KaDeNCe
cd /d "%~dp0"
set "SUM=d8d43cc7640e7aa7e92fd19518c900649f6c3fdf0bfa51e5aa8d6f17f88581ac"
set "SYS=%SystemRoot%\System32"
if not exist "KaDeNCe\KaDeNCe.exe" goto build
if not exist "KaDeNCe\build.txt" goto build
set "HAVE="
set /p HAVE=<"KaDeNCe\build.txt"
if "%HAVE%"=="%SUM%" goto play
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
rem Small fixes come as update.pck next to this file; without one, an older fix must not stay behind.
if exist "update.pck" (copy /y "update.pck" "KaDeNCe\update.pck" >nul) else (if exist "KaDeNCe\update.pck" del "KaDeNCe\update.pck")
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
