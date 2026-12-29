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
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "Local Codex rules" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "## Debugging" || exit /b 1
call :assert_text "%WORKSPACE%\AGENTS.md" "Local project rules" || exit /b 1
call :assert_text "%WORKSPACE%\.cursor\rules\devskills.mdc" "alwaysApply: true" || exit /b 1
call :assert_text "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" "existing.md" || exit /b 1
call :assert_text "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" "AGENTS.md" || exit /b 1
call :assert_text "%USERPROFILE%\.aider.conf.yml" "personal.md" || exit /b 1
if not exist "%USERPROFILE%\.agents\skills\seo\SKILL.md" exit /b 1
if exist "%USERPROFILE%\.agents\skills\errorDocs\SKILL.md" exit /b 1
call "%~dp0..\install.cmd" --workspace "%WORKSPACE%" > "%RUNNER_TEMP%\devskills-reinstall.log" || exit /b 1
findstr /b /c:"write:" "%RUNNER_TEMP%\devskills-reinstall.log" >nul
if not errorlevel 1 (
    type "%RUNNER_TEMP%\devskills-reinstall.log"
    exit /b 1
)
exit /b 0

:assert_text
findstr /l /c:"%~2" "%~1" >nul && exit /b 0
echo Missing "%~2" in "%~1".
exit /b 1
