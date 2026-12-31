@echo off
set "GODOT=godot"
where godot >nul 2>nul || set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Links\godot.exe"
start "" "%GODOT%" --path "%~dp0game" -s "%~dp0tools\volumes\essai.gd"
