@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "FASM_PATH=%FASM_DIR%"
if not "%~1"=="" set "FASM_PATH=%~f1"
if not defined FASM_PATH set "FASM_PATH=C:\Tools\FASM"

if not exist "%FASM_PATH%\fasm.exe" (
    >&2 echo [ERROR] fasm.exe not found in "%FASM_PATH%".
    >&2 echo Pass the FASM directory as an argument or set FASM_DIR.
    exit /b 1
)

if not exist "%FASM_PATH%\INCLUDE\win64a.inc" (
    >&2 echo [ERROR] Windows include files not found in "%FASM_PATH%\INCLUDE".
    exit /b 1
)

rem Resolve FASM_PATH before changing the current directory.
for %%I in ("%FASM_PATH%") do set "FASM_PATH=%%~fI"
if defined INCLUDE (
    set "INCLUDE=%FASM_PATH%\INCLUDE;%INCLUDE%"
) else (
    set "INCLUDE=%FASM_PATH%\INCLUDE"
)

pushd "%~dp0" || exit /b 1
if not exist "build\" mkdir "build"
if not exist "build\" (
    >&2 echo [ERROR] Could not create the build directory.
    popd
    exit /b 1
)

"%FASM_PATH%\fasm.exe" "src\AsmLucentTB.asm" "build\AsmLucentTB.exe"
set "BUILD_EXIT=%errorlevel%"
popd

if not "%BUILD_EXIT%"=="0" (
    >&2 echo [ERROR] Compilation failed with exit code %BUILD_EXIT%.
    exit /b %BUILD_EXIT%
)

echo [SUCCESS] "%~dp0build\AsmLucentTB.exe"
exit /b 0
