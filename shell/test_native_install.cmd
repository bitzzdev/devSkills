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
mkdir "%USERPROFILE%\.codex\agents"
mkdir "%WORKSPACE%"
> "%USERPROFILE%\.codex\AGENTS.md" echo Local Codex rules
> "%USERPROFILE%\.codex\agents\dev.toml" echo ^<!-- Managed by devSkills: Dev profile --^>
> "%USERPROFILE%\.codex\config.toml" echo developer_instructions = 'Keep my Codex instructions.'
>> "%USERPROFILE%\.codex\config.toml" echo [mcp_servers.devsk]
>> "%USERPROFILE%\.codex\config.toml" echo command = "python3"
>> "%USERPROFILE%\.codex\config.toml" echo args = ["/old/devsk/mcp-server/server.py"]
>> "%USERPROFILE%\.codex\config.toml" echo startup_timeout_sec = 60
>> "%USERPROFILE%\.codex\config.toml" echo [features]
>> "%USERPROFILE%\.codex\config.toml" echo shell_tool = true
> "%USERPROFILE%\.codex\hooks.json" echo {"hooks":{"UserPromptSubmit":[{"hooks":[{"type":"command","command":"echo existing"},{"type":"command","command":"devsk mcp watch"}]}]}}
> "%WORKSPACE%\AGENTS.md" echo Local project rules
copy /y "%WORKSPACE%\AGENTS.md" "%RUNNER_TEMP%\devskills-project-rules.md" >nul || exit /b 1
pushd "%WORKSPACE%" || exit /b 1
call "%~dp0..\install.cmd" || exit /b 1
fc /b "%WORKSPACE%\AGENTS.md" "%RUNNER_TEMP%\devskills-project-rules.md" >nul || exit /b 1
if exist "%USERPROFILE%\.agents\skills" exit /b 1
if exist "%USERPROFILE%\.codex\agents\dev.toml" exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "## Human writing" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "Keep my Codex instructions." || exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "shell_tool = true" || exit /b 1
findstr /l /c:"mcp_servers.devsk" /c:"Maximum CI/CD testing" "%USERPROFILE%\.codex\config.toml" >nul && exit /b 1
call :assert_text "%USERPROFILE%\.codex\hooks.json" "echo existing" || exit /b 1
findstr /l /c:"devsk mcp watch" "%USERPROFILE%\.codex\hooks.json" >nul && exit /b 1
call "%~dp0..\install.cmd" --agent codex --personal || exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "## Maximum CI/CD testing" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\hooks.json" "DevSkills CI guard" || exit /b 1
powershell.exe -NoLogo -NoProfile -Command "$ErrorActionPreference='Stop'; $path=Join-Path $env:XDG_CONFIG_HOME 'agent-skills'; $payload=@{tool_input=@{command='cd C:/code && cargo build'}} | ConvertTo-Json -Compress; $payload | powershell.exe -NoLogo -NoProfile -File (Join-Path $path 'devskills-ci-guard.ps1') (Join-Path $path 'bitzzdev.md'); if ($LASTEXITCODE -ne 2) { exit 1 } else { exit 0 }" || exit /b 1
call "%~dp0..\install.cmd" --agent codex --personal > "%RUNNER_TEMP%\devskills-reinstall.log" || exit /b 1
findstr /b /c:"write:" "%RUNNER_TEMP%\devskills-reinstall.log" >nul && exit /b 1
call "%~dp0..\install.cmd" --agent codex || exit /b 1
findstr /l /c:"Maximum CI/CD testing" "%USERPROFILE%\.codex\config.toml" >nul && exit /b 1
findstr /l /c:"DevSkills CI guard" "%USERPROFILE%\.codex\hooks.json" >nul && exit /b 1
popd
exit /b 0

:assert_text
findstr /l /c:"%~2" "%~1" >nul && exit /b 0
echo Missing "%~2" in "%~1".
exit /b 1
