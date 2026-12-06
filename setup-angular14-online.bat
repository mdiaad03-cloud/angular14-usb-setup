@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Angular 14 + Node 16 (fnm) Online Setup

REM ============================================================
REM  Angular 14 + Node 16 (fnm) Portable Setup (ONLINE)
REM  Copy this file to a USB drive and double-click on any
REM  Windows 10/11 PC with open internet to install fnm, Node 16,
REM  Angular CLI 14, and a working Angular 14 (Routing + CSS) app.
REM  Existing Node (e.g. Node 24) will NOT be removed or broken.
REM ============================================================

set "PROJECT_NAME=angular14-app"
set "NODE_VERSION=16"
set "ANGULAR_VERSION=14"
set "TYPES_NODE_VERSION=16.18.126"
set "CUSTOM_PROJECTS_ROOT="
set "NG_CLI_ANALYTICS=false"
set "NODE_OPTIONS="

echo.
echo ============================================================
echo   Angular 14 + Node 16 (fnm) Setup [ONLINE]
echo ============================================================
echo.

REM --- Resolve target projects folder (local drive, never USB) ---
set "PROJECTS_ROOT="
if not "%~1"=="" set "PROJECTS_ROOT=%~1"
if not defined PROJECTS_ROOT if defined CUSTOM_PROJECTS_ROOT set "PROJECTS_ROOT=%CUSTOM_PROJECTS_ROOT%"

if not defined PROJECTS_ROOT (
    call :check_writable "C:\Projects"
    if not errorlevel 1 (
        set "PROJECTS_ROOT=C:\Projects"
    ) else (
        set "PROJECTS_ROOT=%USERPROFILE%\Projects"
    )
)

if "%PROJECTS_ROOT:~-1%"=="\" set "PROJECTS_ROOT=%PROJECTS_ROOT:~0,-1%"

set "PROJECT_DIR=%PROJECTS_ROOT%\%PROJECT_NAME%"
set "REPAIR_EXISTING=0"

if exist "%PROJECT_DIR%\package.json" (
    echo [!] Project already exists at:
    echo     %PROJECT_DIR%
    echo.
    if defined ANGULAR14_NONINTERACTIVE (
        call :pick_next_project_dir
    ) else (
        echo   [1] Repair / apply @types/node fix, npm install, and ng build here
        echo   [2] Create a new folder ^(%PROJECT_NAME%-2, ...^)
        echo   [3] Cancel
        echo.
        choice /c 123 /n /m "Choose [1/2/3]: "
        if errorlevel 3 goto :user_cancel
        if errorlevel 2 (
            call :pick_next_project_dir
        ) else (
            set "REPAIR_EXISTING=1"
        )
    )
) else if exist "%PROJECT_DIR%" (
    rmdir "%PROJECT_DIR%" >nul 2>&1
    if exist "%PROJECT_DIR%" call :pick_next_project_dir
)

echo Target project folder: "%PROJECT_DIR%"
echo.

REM --- Check whether a system Node (e.g. Node 24) exists before fnm ---
set "HAS_SYSTEM_NODE=0"
for /f "delims=" %%S in ('powershell -NoProfile -Command "if ((Get-Command node -All -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike '*fnm*' }).Count -gt 0) { '1' } else { '0' }" 2^>nul') do set "HAS_SYSTEM_NODE=%%S"
if "%HAS_SYSTEM_NODE%"=="0" (
    if exist "%ProgramFiles%\nodejs\node.exe" set "HAS_SYSTEM_NODE=1"
    if exist "%ProgramFiles(x86)%\nodejs\node.exe" set "HAS_SYSTEM_NODE=1"
)
if "%HAS_SYSTEM_NODE%"=="1" (
    echo [i] Existing system Node detected. It will stay untouched as default.
) else (
    echo [i] No existing system Node detected. Node %NODE_VERSION% will be set as fnm default.
)
echo.

REM ============================================================
REM  [1/7] Locate or Install fnm
REM ============================================================
echo [1/7] Checking / installing fnm...
set "FNM_EXE="
call :find_fnm

if not defined FNM_EXE (
    where winget >nul 2>&1
    if not errorlevel 1 (
        echo       Installing fnm via winget...
        winget install --id Schniz.fnm --exact --source winget --accept-package-agreements --accept-source-agreements
        call :find_fnm
    )
)

if not defined FNM_EXE (
    echo       winget did not provide fnm. Downloading fnm release directly from GitHub...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $arch=$env:PROCESSOR_ARCHITECTURE; $zipName=if($arch -eq 'ARM64'){'fnm-arm64.zip'}else{'fnm-windows.zip'}; $url='https://github.com/Schniz/fnm/releases/latest/download/'+$zipName; $zip=Join-Path $env:TEMP ('fnm_'+$PID+'.zip'); $dest=Join-Path $env:LOCALAPPDATA 'fnm'; New-Item -ItemType Directory -Force -Path $dest | Out-Null; Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing; Expand-Archive -Path $zip -DestinationPath $dest -Force; Remove-Item $zip -Force -ErrorAction SilentlyContinue; if($env:ANGULAR14_SKIP_USER_PATH){Write-Host '      Skipping user PATH update (ANGULAR14_SKIP_USER_PATH=1)'} else {$userPath=[Environment]::GetEnvironmentVariable('Path','User'); if(-not $userPath){$userPath=''}; $parts=$userPath -split ';' | Where-Object {$_ -ne ''}; if($parts -notcontains $dest){[Environment]::SetEnvironmentVariable('Path', (($parts + $dest) -join ';'), 'User')}}"
    call :find_fnm
)

if not defined FNM_EXE (
    set "FAIL_REASON=Could not install fnm. Check your internet connection or use setup-angular14-offline.bat."
    goto :fail
)

for %%F in ("%FNM_EXE%") do set "FNM_BIN_DIR=%%~dpF"
set "FNM_BIN_DIR=%FNM_BIN_DIR:~0,-1%"
set "PATH=%FNM_BIN_DIR%;%PATH%"
"%FNM_EXE%" --version
if errorlevel 1 (
    set "FAIL_REASON=fnm was found at %FNM_EXE% but failed to execute."
    goto :fail
)
echo.

REM ============================================================
REM  [2/7] Install Node 16 via fnm and activate in this session
REM ============================================================
echo [2/7] Installing Node %NODE_VERSION% via fnm...
for /f "tokens=1* delims= " %%A in ('"%FNM_EXE%" env --shell cmd') do (
    if /i "%%A"=="SET" set "%%B"
)

set "HAD_FNM_DEFAULT=0"
if exist "%FNM_DIR%\aliases\default" set "HAD_FNM_DEFAULT=1"

call "%FNM_EXE%" install %NODE_VERSION%
if errorlevel 1 (
    set "FAIL_REASON=fnm failed to install Node %NODE_VERSION%. Check internet access or use setup-angular14-offline.bat."
    goto :fail
)

if "%HAD_FNM_DEFAULT%"=="0" (
    if "%HAS_SYSTEM_NODE%"=="1" (
        call "%FNM_EXE%" default system >nul 2>&1
    ) else (
        call "%FNM_EXE%" default %NODE_VERSION% >nul 2>&1
    )
)

call "%FNM_EXE%" use %NODE_VERSION%
if errorlevel 1 (
    set "FAIL_REASON=fnm failed to switch to Node %NODE_VERSION%."
    goto :fail
)

set "ACTIVE_NODE="
for /f "delims=" %%V in ('node -v 2^>nul') do set "ACTIVE_NODE=%%V"
echo       Active Node in setup session: %ACTIVE_NODE%
echo %ACTIVE_NODE%| findstr /b /c:"v%NODE_VERSION%." >nul
if errorlevel 1 (
    set "FAIL_REASON=Expected Node v%NODE_VERSION%.x to be active, but got '%ACTIVE_NODE%'."
    goto :fail
)
echo.

REM ============================================================
REM  [3/7] Install Angular CLI 14 globally under Node 16
REM ============================================================
echo [3/7] Checking / installing Angular CLI %ANGULAR_VERSION%...
set "NPM_PREFIX="
for /f "delims=" %%P in ('call npm config get prefix 2^>nul') do set "NPM_PREFIX=%%P"
if defined NPM_PREFIX (
    call :check_writable "%NPM_PREFIX%"
    if errorlevel 1 set "NPM_PREFIX="
)
if not defined NPM_PREFIX (
    set "NPM_PREFIX=%FNM_MULTISHELL_PATH%"
    set "npm_config_prefix=%FNM_MULTISHELL_PATH%"
)
if not exist "%NPM_PREFIX%" mkdir "%NPM_PREFIX%" >nul 2>&1
if /i not "%NPM_PREFIX%"=="%FNM_MULTISHELL_PATH%" set "PATH=%FNM_MULTISHELL_PATH%;%NPM_PREFIX%;%PATH%"

set "NEED_NG_CLI=1"
if exist "%NPM_PREFIX%\ng.cmd" (
    call "%NPM_PREFIX%\ng.cmd" version 2>nul | findstr /c:"Angular CLI: %ANGULAR_VERSION%." >nul && set "NEED_NG_CLI=0"
)

if "%NEED_NG_CLI%"=="1" (
    echo       Installing @angular/cli@%ANGULAR_VERSION%...
    call npm install -g @angular/cli@%ANGULAR_VERSION% --no-audit --no-fund --fetch-timeout=30000
    if errorlevel 1 (
        set "FAIL_REASON=Failed to install @angular/cli@%ANGULAR_VERSION%. If behind a restricted network, switch to hotspot or use setup-angular14-offline.bat."
        goto :fail
    )
) else (
    echo       Angular CLI %ANGULAR_VERSION% is already active.
)

call "%NPM_PREFIX%\ng.cmd" analytics disable >nul 2>&1
call "%NPM_PREFIX%\ng.cmd" version
if errorlevel 1 (
    set "FAIL_REASON=ng version failed after installing Angular CLI %ANGULAR_VERSION%."
    goto :fail
)
echo.

REM ============================================================
REM  [4/7] Create Angular 14 project + @types/node fix + .nvmrc
REM ============================================================
echo [4/7] Setting up Angular 14 project (Routing + CSS)...
if not exist "%PROJECTS_ROOT%" (
    mkdir "%PROJECTS_ROOT%"
    if errorlevel 1 (
        set "FAIL_REASON=Could not create projects directory: %PROJECTS_ROOT%"
        goto :fail
    )
)

if "%REPAIR_EXISTING%"=="0" (
    cd /d "%PROJECTS_ROOT%"
    set "SKIP_GIT_FLAG="
    where git >nul 2>&1 || set "SKIP_GIT_FLAG=--skip-git"
    call "%NPM_PREFIX%\ng.cmd" new "%PROJECT_NAME%" --routing --style=css --package-manager=npm --interactive=false --skip-install %SKIP_GIT_FLAG%
    if errorlevel 1 (
        set "FAIL_REASON=ng new %PROJECT_NAME% failed."
        goto :fail
    )
)

cd /d "%PROJECT_DIR%"
if errorlevel 1 (
    set "FAIL_REASON=Could not enter project folder: %PROJECT_DIR%"
    goto :fail
)

echo       Pinning @types/node to %TYPES_NODE_VERSION% and writing .nvmrc...
node -e "const fs=require('fs'); const p='package.json'; const pkg=JSON.parse(fs.readFileSync(p,'utf8')); pkg.devDependencies=pkg.devDependencies||{}; pkg.devDependencies['@types/node']='%TYPES_NODE_VERSION%'; pkg.overrides=Object.assign({},pkg.overrides||{},{'@types/node':'%TYPES_NODE_VERSION%'}); fs.writeFileSync(p,JSON.stringify(pkg,null,2)+'\n','utf8'); fs.writeFileSync('.nvmrc','%NODE_VERSION%\n','utf8');"
if errorlevel 1 (
    set "FAIL_REASON=Failed to update package.json or write .nvmrc."
    goto :fail
)

echo       Running npm install (this may take 1-2 minutes)...
call npm install --no-audit --no-fund --fetch-timeout=30000
if errorlevel 1 (
    set "FAIL_REASON=npm install failed inside %PROJECT_DIR%."
    goto :fail
)
echo.

REM ============================================================
REM  [5/7] Verify ng build under Node 16
REM ============================================================
echo [5/7] Verifying ng build under Node %NODE_VERSION%...
if exist "%PROJECT_DIR%\node_modules\.bin\ng.cmd" (
    call "%PROJECT_DIR%\node_modules\.bin\ng.cmd" build
) else (
    call npx ng build
)
if errorlevel 1 (
    set "FAIL_REASON=ng build failed. If you saw out-of-memory errors, close heavy apps and retry."
    goto :fail
)
echo.

REM ============================================================
REM  [6/7] Create serve.bat & configure PowerShell profile
REM ============================================================
echo [6/7] Creating serve.bat and configuring PowerShell auto-switch...
node -e "const fs=require('fs'), P=String.fromCharCode(37), Q=String.fromCharCode(34); const L=['@echo off','setlocal EnableExtensions DisableDelayedExpansion','title Angular 14 Dev Server (Node %NODE_VERSION%)','set '+Q+'NG_CLI_ANALYTICS=false'+Q,'set '+Q+'NODE_OPTIONS='+Q,'set '+Q+'FNM_EXE='+Q,'for /f '+Q+'delims='+Q+' '+P+P+'I in (\x27where fnm.exe 2^>nul\x27) do if not defined FNM_EXE set '+Q+'FNM_EXE='+P+P+'I'+Q,'if not defined FNM_EXE if exist '+Q+P+'LOCALAPPDATA'+P+'\\Microsoft\\WinGet\\Links\\fnm.exe'+Q+' set '+Q+'FNM_EXE='+P+'LOCALAPPDATA'+P+'\\Microsoft\\WinGet\\Links\\fnm.exe'+Q,'if not defined FNM_EXE if exist '+Q+P+'LOCALAPPDATA'+P+'\\fnm\\fnm.exe'+Q+' set '+Q+'FNM_EXE='+P+'LOCALAPPDATA'+P+'\\fnm\\fnm.exe'+Q,'if not defined FNM_EXE for /d '+P+P+'D in ('+Q+P+'LOCALAPPDATA'+P+'\\Microsoft\\WinGet\\Packages\\Schniz.fnm*'+Q+') do for /f '+Q+'delims='+Q+' '+P+P+'I in (\x27dir /b /s '+Q+P+P+'D\\fnm.exe'+Q+' 2^>nul\x27) do if not defined FNM_EXE set '+Q+'FNM_EXE='+P+P+'I'+Q,'if not defined FNM_EXE (','  echo [ERROR] fnm.exe was not found. Re-run setup.','  pause','  exit /b 1',')','for /f '+Q+'tokens=1* delims= '+Q+' '+P+P+'A in (\x27'+Q+P+'FNM_EXE'+P+Q+' env --shell cmd\x27) do if /i '+Q+P+P+'A'+Q+'=='+Q+'SET'+Q+' set '+Q+P+P+'B'+Q,'call '+Q+P+'FNM_EXE'+P+Q+' use %NODE_VERSION%','if errorlevel 1 (','  echo [ERROR] Failed to switch to Node %NODE_VERSION%.','  pause','  exit /b 1',')','cd /d '+Q+P+'~dp0'+Q,'echo Starting Angular 14 dev server on Node:','node -v','if exist '+Q+'.\\node_modules\\.bin\\ng.cmd'+Q+' (call '+Q+'.\\node_modules\\.bin\\ng.cmd'+Q+' serve -o) else (call npx ng serve -o)','if errorlevel 1 (','  echo.','  echo [ERROR] ng serve exited with an error.','  pause','  exit /b 1',')']; fs.writeFileSync('serve.bat', L.join('\r\n')+'\r\n', 'ascii');"
if errorlevel 1 (
    set "FAIL_REASON=Failed to generate serve.bat."
    goto :fail
)

if not defined ANGULAR14_SKIP_PROFILE (
    call :configure_ps_profile powershell.exe
    where pwsh.exe >nul 2>&1 && call :configure_ps_profile pwsh.exe
) else (
    echo       Skipping PowerShell profile update ^(ANGULAR14_SKIP_PROFILE=1^).
)
echo.

REM ============================================================
REM  [7/7] Open Project in VS Code
REM ============================================================
echo [7/7] Opening project in VS Code...
if defined ANGULAR14_SKIP_VSCODE (
    echo       Skipping VS Code launch ^(ANGULAR14_SKIP_VSCODE=1^).
    goto :done
)

set "CODE_CMD="
for /f "delims=" %%C in ('where code.cmd 2^>nul') do if not defined CODE_CMD set "CODE_CMD=%%C"
if not defined CODE_CMD if exist "%LOCALAPPDATA%\Programs\Microsoft VS Code\bin\code.cmd" set "CODE_CMD=%LOCALAPPDATA%\Programs\Microsoft VS Code\bin\code.cmd"
if not defined CODE_CMD if exist "%ProgramFiles%\Microsoft VS Code\bin\code.cmd" set "CODE_CMD=%ProgramFiles%\Microsoft VS Code\bin\code.cmd"
if not defined CODE_CMD if exist "%ProgramFiles(x86)%\Microsoft VS Code\bin\code.cmd" set "CODE_CMD=%ProgramFiles(x86)%\Microsoft VS Code\bin\code.cmd"

if defined CODE_CMD (
    call "%CODE_CMD%" "%PROJECT_DIR%"
) else (
    echo       [!] VS Code was not found on this PC.
    echo           Install VS Code and open folder: %PROJECT_DIR%
)

:done
echo.
echo ============================================================
echo   ALL DONE!
echo ============================================================
echo   Project folder : %PROJECT_DIR%
echo   Active Node    : %ACTIVE_NODE% ^(via fnm^)
echo   Start server   : Double-click "%PROJECT_DIR%\serve.bat"
echo                    OR inside VS Code terminal run: ng serve -o
echo ============================================================
chcp 65001 >nul
node -e "console.log('\n  \u0635\u0644\u064a \u0639\u0644\u064a \u0627\u0644\u0646\u0628\u064a\n')"
echo ============================================================
echo.
if not defined ANGULAR14_NO_PAUSE pause
exit /b 0

:user_cancel
echo Setup cancelled by user.
if not defined ANGULAR14_NO_PAUSE pause
exit /b 0

:fail
echo.
echo ============================================================
echo   [ERROR] Setup did not complete!
echo   %FAIL_REASON%
echo ============================================================
echo.
if not defined ANGULAR14_NO_PAUSE pause
exit /b 1

REM ============================================================
REM  Subroutines
REM ============================================================

:check_writable
set "_CW_DIR=%~1"
set "_CW_CREATED=0"
if not exist "%_CW_DIR%" (
    mkdir "%_CW_DIR%" >nul 2>&1
    if errorlevel 1 exit /b 1
    set "_CW_CREATED=1"
)
set "_CW_PROBE=%_CW_DIR%\.write_probe_%RANDOM%.tmp"
echo ok > "%_CW_PROBE%" 2>nul
if errorlevel 1 (
    if "%_CW_CREATED%"=="1" rmdir "%_CW_DIR%" >nul 2>&1
    exit /b 1
)
del /q "%_CW_PROBE%" >nul 2>&1
if "%_CW_CREATED%"=="1" rmdir "%_CW_DIR%" >nul 2>&1
exit /b 0

:pick_next_project_dir
set "_N=2"
:pick_loop
set "_CANDIDATE_NAME=%PROJECT_NAME%-%_N%"
set "_CANDIDATE_DIR=%PROJECTS_ROOT%\%_CANDIDATE_NAME%"
if exist "%_CANDIDATE_DIR%" (
    set /a _N+=1
    goto :pick_loop
)
set "PROJECT_NAME=%_CANDIDATE_NAME%"
set "PROJECT_DIR=%_CANDIDATE_DIR%"
exit /b 0

:find_fnm
set "FNM_EXE="
for /f "delims=" %%I in ('where fnm.exe 2^>nul') do if not defined FNM_EXE set "FNM_EXE=%%I"
if not defined FNM_EXE if exist "%LOCALAPPDATA%\Microsoft\WinGet\Links\fnm.exe" set "FNM_EXE=%LOCALAPPDATA%\Microsoft\WinGet\Links\fnm.exe"
if not defined FNM_EXE if exist "%LOCALAPPDATA%\fnm\fnm.exe" set "FNM_EXE=%LOCALAPPDATA%\fnm\fnm.exe"
if not defined FNM_EXE if exist "%USERPROFILE%\.fnm\fnm.exe" set "FNM_EXE=%USERPROFILE%\.fnm\fnm.exe"
if not defined FNM_EXE if exist "%ProgramFiles%\fnm\fnm.exe" set "FNM_EXE=%ProgramFiles%\fnm\fnm.exe"
if not defined FNM_EXE if exist "%USERPROFILE%\scoop\shims\fnm.exe" set "FNM_EXE=%USERPROFILE%\scoop\shims\fnm.exe"
if not defined FNM_EXE if exist "C:\ProgramData\chocolatey\bin\fnm.exe" set "FNM_EXE=C:\ProgramData\chocolatey\bin\fnm.exe"
if not defined FNM_EXE (
    for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\Schniz.fnm*") do (
        for /f "delims=" %%I in ('dir /b /s "%%D\fnm.exe" 2^>nul') do (
            if not defined FNM_EXE set "FNM_EXE=%%I"
        )
    )
)
exit /b 0

:configure_ps_profile
set "_PS_BIN=%~1"
set "_PS_PROFILE_PATH="
for /f "delims=" %%P in ('%_PS_BIN% -NoProfile -ExecutionPolicy Bypass -Command "$PROFILE" 2^>nul') do set "_PS_PROFILE_PATH=%%P"
if not defined _PS_PROFILE_PATH exit /b 0

%_PS_BIN% -NoProfile -ExecutionPolicy Bypass -Command "try { Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force -ErrorAction Stop } catch {}" >nul 2>&1

node -e "const fs=require('fs'), path=require('path'), Q=String.fromCharCode(34); const p=process.argv[1]; fs.mkdirSync(path.dirname(p),{recursive:true}); const marker='# >>> fnm (Node 16 / .nvmrc auto-switch) >>>'; const block=[marker,'$__fnmCmd = Get-Command fnm -ErrorAction SilentlyContinue','if (-not $__fnmCmd) {','    foreach ($__p in @((Join-Path $env:LOCALAPPDATA '+Q+'Microsoft\\WinGet\\Links\\fnm.exe'+Q+'), (Join-Path $env:LOCALAPPDATA '+Q+'fnm\\fnm.exe'+Q+'))) {','        if (Test-Path $__p) {','            $env:Path = (Split-Path $__p) + '+Q+';'+Q+' + $env:Path','            $__fnmCmd = Get-Command fnm -ErrorAction SilentlyContinue','            break','        }','    }','}','if ($__fnmCmd) {','    fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression','    if ((Test-Path .nvmrc) -or (Test-Path .node-version)) {','        fnm use --silent-if-unchanged','    }','}','Remove-Variable __fnmCmd, __p -ErrorAction SilentlyContinue','# <<< fnm (Node 16 / .nvmrc auto-switch) <<<'].join('\r\n'); const cur=fs.existsSync(p)?fs.readFileSync(p,'utf8'):''; if(cur.indexOf(marker)===-1 && cur.indexOf('fnm env')===-1){ const sep=(cur.length>0 && !cur.endsWith('\n'))?'\r\n\r\n':(cur.length>0?'\r\n':''); fs.writeFileSync(p, cur+sep+block+'\r\n', 'utf8'); console.log('      Updated PowerShell profile: '+p); } else { console.log('      PowerShell profile already has fnm configured: '+p); }" "%_PS_PROFILE_PATH%"
exit /b 0
