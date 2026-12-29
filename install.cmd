@echo off
setlocal DisableDelayedExpansion
set "DEVS_AGENTS="
set "DEVS_WORKSPACE="
set "DEVS_DRY=0"
set "DEVS_PERSONAL=1"
set "DEVS_GLOBAL=0"
set "DEVS_ACTION="
set "DEVS_PROMPT_HOOKS=1"
:options
if "%~1"=="" goto run
if /i "%~1"=="--agent" goto agent
if /i "%~1"=="--workspace" goto workspace
if /i "%~1"=="--forget-workspace" goto forget
if /i "%~1"=="--list-workspaces" goto list
if /i "%~1"=="--dry-run" goto dry
if /i "%~1"=="--global-only" goto global
if /i "%~1"=="--personal" goto personal
if /i "%~1"=="--no-personal" goto no_personal
if /i "%~1"=="--no-prompt-hooks" goto no_prompt_hooks
if /i "%~1"=="--help" goto help
echo Unknown option: "%~1" 1>&2
exit /b 2
:agent
if "%~2"=="" goto missing
set "DEVS_AGENTS=%DEVS_AGENTS% %~2"
shift /1
goto next
:workspace
if "%~2"=="" goto missing
set "DEVS_WORKSPACE=%~f2"
shift /1
goto next
:forget
if "%~2"=="" goto missing
set "DEVS_ACTION=forget"
goto workspace
:list
set "DEVS_ACTION=list"
goto next
:dry
set "DEVS_DRY=1"
goto next
:global
set "DEVS_GLOBAL=1"
goto next
:personal
set "DEVS_PERSONAL=1"
goto next
:no_personal
set "DEVS_PERSONAL=0"
goto next
:no_prompt_hooks
set "DEVS_PROMPT_HOOKS=0"
goto next
:missing
echo Missing value for "%~1". 1>&2
exit /b 2
:help
echo Usage: install.cmd [--agent NAME] [--workspace PATH] [--global-only] [--dry-run] [--no-personal] [--no-prompt-hooks]
exit /b 0
:next
shift /1
goto options
:run
powershell.exe -NoLogo -NoProfile -File "%~dp0scripts\install-windows.ps1"
exit /b %errorlevel%
