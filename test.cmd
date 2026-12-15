@echo off
rem Runs every tests/test_*.gd headless. Exits non-zero on failure.
rem Set GODOT to your Godot 4.7.2 console executable, or put it in tools\godot\.
setlocal
cd /d "%~dp0"
if not defined GODOT set GODOT=tools\godot\Godot_v4.7.2-stable_win64_console.exe
"%GODOT%" --headless --path . --import
"%GODOT%" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gprefix=test_ -gexit
exit /b %ERRORLEVEL%
