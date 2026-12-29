param([string]$Format, [string]$Fallback)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$directory = (Get-Location).ProviderPath
$root = $directory
if (Get-Command git -ErrorAction SilentlyContinue) {
    $gitRoot = & cmd.exe /d /c 'git rev-parse --show-toplevel 2>nul'
    if ($LASTEXITCODE -eq 0 -and $gitRoot) { $root = [IO.Path]::GetFullPath($gitRoot) }
}
$path = $Fallback
while ($directory) {
    $candidate = Join-Path $directory 'AGENTS.md'
    if ([IO.File]::Exists($candidate)) { $path = $candidate; break }
    if ($directory -eq $root) { break }
    $directory = Split-Path -Parent $directory
}
if (![IO.File]::Exists($path)) { exit 0 }
$rules = "FOLLOW THESE RULES`n`n" + [IO.File]::ReadAllText($path)
if ($Format -eq 'copilot') {
    $event = [Console]::In.ReadToEnd() | ConvertFrom-Json
    if ($event.transformedPrompt -is [string]) {
        @{ modifiedTransformedPrompt = "$rules`n`n$($event.transformedPrompt)" } | ConvertTo-Json -Compress
    } else { '{}' }
} else {
    [Console]::Write($rules)
}
