@echo off
rem Runs every tests/test_*.gd headless. Exits non-zero on failure.
rem Set GODOT to your Godot 4.7.2 console executable, or put it in tools\godot\.
setlocal
cd /d "%~dp0"
if not defined GODOT set GODOT=tools\godot\Godot_v4.7.2-stable_win64_console.exe
set LOG=%TEMP%\gut_run_%RANDOM%.log
"%GODOT%" --headless --path . --import >nul 2>&1
"%GODOT%" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gprefix=test_ -gexit > "%LOG%" 2>&1
set STATUS=%ERRORLEVEL%
type "%LOG%"
rem GUT skips a test script that fails to parse and still reports success,
rem so any script error fails the run.
findstr /C:"SCRIPT ERROR" "%LOG%" >nul
if not errorlevel 1 (
  echo FAILED: script errors above ^(a test or core script did not load^).
  del "%LOG%"
  exit /b 1
)
del "%LOG%"
exit /b %STATUS%
