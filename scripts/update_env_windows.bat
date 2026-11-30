@echo off
title Update JioFiber B2BUA .env (OTP Provisioning)
color 0A

:: Auto-elevate to Administrator if needed (required to write Program Files and restart service)
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [*] Requesting Administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo =====================================================================
echo    JioFiber SIP B2BUA - Update .env via OTP Provisioner
echo =====================================================================
echo.

set "TARGET_DIR="
set "EXE_PATH="

if exist "C:\Program Files\JioFiberB2BUA\b2bua_msvc.exe" (
    set "TARGET_DIR=C:\Program Files\JioFiberB2BUA"
    set "EXE_PATH=C:\Program Files\JioFiberB2BUA\b2bua_msvc.exe"
) else if exist "%~dp0..\bin\windows-x64\b2bua_msvc.exe" (
    pushd "%~dp0.."
    set "TARGET_DIR=%CD%"
    set "EXE_PATH=%CD%\bin\windows-x64\b2bua_msvc.exe"
    popd
) else if exist "%~dp0..\b2bua_msvc.exe" (
    pushd "%~dp0.."
    set "TARGET_DIR=%CD%"
    set "EXE_PATH=%CD%\b2bua_msvc.exe"
    popd
) else (
    echo [!] ERROR: b2bua_msvc.exe not found in C:\Program Files\JioFiberB2BUA or repo folder.
    pause
    exit /b 1
)

echo [*] Target directory: %TARGET_DIR%
echo [*] Executable:       %EXE_PATH%
echo.

:: Stop Windows Service if installed
set "SVC_INSTALLED=0"
sc query JioFiberB2BUA >nul 2>&1
if %errorLevel% equ 0 (
    set "SVC_INSTALLED=1"
    echo [*] Stopping JioFiberB2BUA service...
    net stop JioFiberB2BUA >nul 2>&1
    timeout /t 2 /nobreak >nul
)

taskkill /F /IM b2bua_msvc.exe >nul 2>&1

:: Run interactive OTP provisioner in target directory
pushd "%TARGET_DIR%"
"%EXE_PATH%" --provision
set "PROV_RC=%errorLevel%"
popd

echo.
if %PROV_RC% neq 0 (
    echo [!] OTP provisioning exited with code %PROV_RC%.
) else (
    echo [x] .env updated successfully in %TARGET_DIR%\.env
)

:: Restart Windows Service if it was installed
if "%SVC_INSTALLED%"=="1" (
    echo [*] Starting JioFiberB2BUA service...
    net start JioFiberB2BUA
)

echo.
pause
