@echo off
setlocal
set "USERPROFILE=%RUNNER_TEMP%\devskills test home"
set "XDG_CONFIG_HOME=%USERPROFILE%\.config"
set "WORKSPACE=%RUNNER_TEMP%\devskills test project"
set "CODEX_HOME="
set "CLAUDE_CONFIG_DIR="
set "PI_CODING_AGENT_DIR="
set "GEMINI_CLI_HOME="
set "COPILOT_HOME="
mkdir "%USERPROFILE%\.codex"
mkdir "%XDG_CONFIG_HOME%\kilo"
mkdir "%WORKSPACE%"
> "%USERPROFILE%\.codex\AGENTS.md" echo Local Codex rules
> "%WORKSPACE%\AGENTS.md" echo Local project rules
> "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" echo {"instructions":["existing.md"]}
> "%USERPROFILE%\.aider.conf.yml" echo read: personal.md
call "%~dp0..\install.cmd" --workspace "%WORKSPACE%" || exit /b 1
findstr /x /c:"Local Codex rules" "%USERPROFILE%\.codex\AGENTS.md" >nul || exit /b 1
findstr /x /c:"## Debugging" "%USERPROFILE%\.codex\AGENTS.md" >nul || exit /b 1
findstr /x /c:"Local project rules" "%WORKSPACE%\AGENTS.md" >nul || exit /b 1
findstr /x /c:"alwaysApply: true" "%WORKSPACE%\.cursor\rules\devskills.mdc" >nul || exit /b 1
findstr /c:"existing.md" "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" >nul || exit /b 1
findstr /c:"AGENTS.md" "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" >nul || exit /b 1
findstr /c:"personal.md" "%USERPROFILE%\.aider.conf.yml" >nul || exit /b 1
if not exist "%USERPROFILE%\.agents\skills\seo\SKILL.md" exit /b 1
if exist "%USERPROFILE%\.agents\skills\errorDocs\SKILL.md" exit /b 1
call "%~dp0..\install.cmd" --workspace "%WORKSPACE%" > "%RUNNER_TEMP%\devskills-reinstall.log" || exit /b 1
findstr /b /c:"write:" "%RUNNER_TEMP%\devskills-reinstall.log" >nul
if not errorlevel 1 exit /b 1
exit /b 0
