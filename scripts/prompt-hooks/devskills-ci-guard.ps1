param([string]$PersonalRules)
$ErrorActionPreference = 'Stop'
try {
    $event = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $command = ([string]$event.tool_input.command).Replace('\', '/').Replace([char]9, [char]32)
} catch { exit 0 }
$patterns = [IO.File]::ReadAllLines((Join-Path $PSScriptRoot 'ci-command-patterns.txt')) -join '|'
$prefix = '(^|[;&|()])[ ]*((command|exec|env|sudo)[ ]+|[a-z_][a-z0-9_]*=[^ ;&|()]+[ ]+)*([^ ;&|()]*/)?'
if ($command -match "(?m)$prefix($patterns)([ ;&|()]|$)") {
    [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    [Console]::Error.WriteLine("Local build, test, or dependency installation blocked. Use the project CI runner.`n`nFOLLOW THESE RULES`n")
    [Console]::Error.Write([IO.File]::ReadAllText($PersonalRules))
    exit 2
}
