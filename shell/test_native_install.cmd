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
mkdir "%XDG_CONFIG_HOME%\agent-skills"
mkdir "%WORKSPACE%"
> "%USERPROFILE%\.codex\AGENTS.md" echo Local Codex rules
> "%USERPROFILE%\.codex\config.toml" echo developer_instructions = 'Keep my Codex instructions.'
>> "%USERPROFILE%\.codex\config.toml" echo [features]
>> "%USERPROFILE%\.codex\config.toml" echo shell_tool = true
> "%USERPROFILE%\.codex\hooks.json" echo {"other":true,"hooks":{"UserPromptSubmit":[{"hooks":[{"type":"command","command":"echo existing"}]}]}}
> "%WORKSPACE%\AGENTS.md" echo Local project rules
copy /y "%WORKSPACE%\AGENTS.md" "%RUNNER_TEMP%\devskills-project-rules.md" >nul
> "%XDG_CONFIG_HOME%\agent-skills\workspaces" echo %WORKSPACE%
copy /y "%XDG_CONFIG_HOME%\agent-skills\workspaces" "%RUNNER_TEMP%\devskills-workspaces.txt" >nul || exit /b 1
> "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" echo {"instructions":["existing.md"]}
> "%USERPROFILE%\.aider.conf.yml" echo read: personal.md
pushd "%WORKSPACE%" || exit /b 1
call "%~dp0..\install.cmd" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "Local Codex rules" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "## Debugging" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "## Commits, progress, and issues" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "## Architecture and stack research" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "## Production readiness" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "## CLI authentication, CI, and deployments" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "## Human writing" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "Keep my Codex instructions." || exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "shell_tool = true" || exit /b 1
call :assert_text "%XDG_CONFIG_HOME%\agent-skills\bitzzdev.md" "## Maximum CI/CD testing" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\agents\dev.toml" "## Architecture and stack research" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\agents\dev.toml" "## Maximum CI/CD testing" || exit /b 1
call :assert_text "%USERPROFILE%\.copilot\agents\dev.agent.md" "name: Dev" || exit /b 1
findstr /l /c:"Bitzzdev repository workflow" "%USERPROFILE%\.codex\AGENTS.md" >nul && exit /b 1
fc /b "%WORKSPACE%\AGENTS.md" "%RUNNER_TEMP%\devskills-project-rules.md" >nul || exit /b 1
for /f "delims=" %%F in ('dir /a /b "%WORKSPACE%"') do if /i not "%%F"=="AGENTS.md" exit /b 1
fc /b "%XDG_CONFIG_HOME%\agent-skills\workspaces" "%RUNNER_TEMP%\devskills-workspaces.txt" >nul || exit /b 1
call :assert_text "%USERPROFILE%\.kiro\steering\devskills.md" "inclusion: always" || exit /b 1
call :assert_text "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" "existing.md" || exit /b 1
call :assert_text "%XDG_CONFIG_HOME%\kilo\kilo.jsonc" "AGENTS.md" || exit /b 1
call :assert_text "%USERPROFILE%\.aider.conf.yml" "personal.md" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\hooks.json" "echo existing" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\hooks.json" "DevSkills prompt rules" || exit /b 1
call :assert_text "%USERPROFILE%\.copilot\hooks\devskills-prompt-rules.json" "userPromptTransformed" || exit /b 1
if not exist "%XDG_CONFIG_HOME%\opencode\plugins\devskills-prompt-rules.js" exit /b 1
powershell.exe -NoLogo -NoProfile -Command "$ErrorActionPreference='Stop'; Set-Location -LiteralPath $env:WORKSPACE; $settings=Get-Content -Raw -LiteralPath (Join-Path $env:USERPROFILE '.codex/hooks.json') | ConvertFrom-Json; $command=$settings.hooks.UserPromptSubmit[1].hooks[0].command; $output=Invoke-Expression $command; if (($output -join [char]10) -notlike '*FOLLOW THESE RULES*Local Codex rules*' -or ($output -join [char]10) -like '*Local project rules*') { exit 1 }" || exit /b 1
for /d %%S in ("%~dp0..\skills\*") do (
    fc /b "%%~fS\SKILL.md" "%USERPROFILE%\.agents\skills\%%~nxS\SKILL.md" >nul || exit /b 1
)
if not exist "%USERPROFILE%\.agents\skills\minecraft-fabric-mod\references\fabric-mod-json.md" exit /b 1
if exist "%USERPROFILE%\.agents\skills\human-writing\SKILL.md" exit /b 1
if exist "%USERPROFILE%\.agents\skills\errorDocs\SKILL.md" exit /b 1
call "%~dp0..\install.cmd" > "%RUNNER_TEMP%\devskills-reinstall.log" || exit /b 1
popd
findstr /b /c:"write:" "%RUNNER_TEMP%\devskills-reinstall.log" >nul
if not errorlevel 1 (
    type "%RUNNER_TEMP%\devskills-reinstall.log"
    exit /b 1
)
call "%~dp0..\install.cmd" --agent codex --main > "%RUNNER_TEMP%\devskills-main.log" || exit /b 1
if exist "%USERPROFILE%\.codex\agents\dev.toml" exit /b 1
call :assert_text "%USERPROFILE%\.codex\AGENTS.md" "Local Codex rules" || exit /b 1
call :assert_text "%USERPROFILE%\.codex\config.toml" "## Maximum CI/CD testing" || exit /b 1
call "%~dp0..\install.cmd" --agent codex > "%RUNNER_TEMP%\devskills-subagent.log" || exit /b 1
if not exist "%USERPROFILE%\.codex\agents\dev.toml" exit /b 1
findstr /l /c:"Maximum CI/CD testing" "%USERPROFILE%\.codex\config.toml" >nul && exit /b 1
exit /b 0

:assert_text
findstr /l /c:"%~2" "%~1" >nul && exit /b 0
echo Missing "%~2" in "%~1".
exit /b 1
