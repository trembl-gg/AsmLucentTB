@echo off
setlocal
title AsmLucentTB - FASM x64 Builder
cd /d "%~dp0"

rem Override the FASM location with:  set FASM_DIR=D:\FASM
if not defined FASM_DIR set "FASM_DIR=C:\Tools\FASM"
set "FASM=%FASM_DIR%\fasm.exe"

if not exist "%FASM%" (
    echo [ERROR] fasm.exe not found: %FASM%
    if /I not "%~1"=="--ci" pause
    exit /b 1
)

if not exist "%FASM_DIR%\INCLUDE\WIN64A.INC" (
    echo [ERROR] WIN64A.INC not found in %FASM_DIR%\INCLUDE
    if /I not "%~1"=="--ci" pause
    exit /b 1
)

if not exist "src\AsmLucentTB.ico" (
    echo [ERROR] src\AsmLucentTB.ico not found.
    if /I not "%~1"=="--ci" pause
    exit /b 1
)

rem FASM reads include paths from the INCLUDE variable
set "INCLUDE=%FASM_DIR%\INCLUDE"

if not exist build mkdir build

echo ==========================================
echo          AsmLucentTB x64 Builder
echo ==========================================
echo.
echo [1/1] Compiling...

"%FASM%" src\AsmLucentTB.asm build\AsmLucentTB.exe
if errorlevel 1 (
    echo.
    echo [ERROR] Compilation failed.
    if /I not "%~1"=="--ci" pause
    exit /b 1
)

echo.
echo [SUCCESS] build\AsmLucentTB.exe
if /I not "%~1"=="--ci" pause
