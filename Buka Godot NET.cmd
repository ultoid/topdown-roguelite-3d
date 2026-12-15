@echo off
set "DOTNET_ROOT=%LOCALAPPDATA%\GodotMcpDotnet10"
set "DOTNET_ROOT_X64=%DOTNET_ROOT%"
set "PATH=%DOTNET_ROOT%;%PATH%"
start "" "%~dp0Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe" --path "%~dp0." --editor
