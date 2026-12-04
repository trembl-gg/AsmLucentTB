@echo off
cd /d "%~dp0"
del /q build\*.exe 2>nul
echo [SUCCESS] Clean completed.
