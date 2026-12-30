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

function Get-AuthStatus([string]$Cli, [string]$Server) {
    $command = Get-Command $Cli -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$command) { return '' }
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $command.Path
    $info.Arguments = "auth status --hostname $Server"
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.RedirectStandardInput = $true
    $info.EnvironmentVariables['GH_PROMPT_DISABLED'] = '1'
    $info.EnvironmentVariables['GLAB_NO_PROMPT'] = '1'
    $info.EnvironmentVariables['NO_COLOR'] = '1'
    $process = New-Object Diagnostics.Process
    $process.StartInfo = $info
    try {
        [void]$process.Start()
        $process.StandardInput.Close()
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (!$process.WaitForExit(3500)) { $process.Kill(); return '' }
        return $stdout.Result + "`n" + $stderr.Result
    } catch {
        return ''
    } finally {
        $process.Dispose()
    }
}

$github = $null
$candidate = $null
foreach ($line in ((Get-AuthStatus 'gh' 'github.com') -split '\r?\n')) {
    if ($line -match 'Logged in to github\.com account ([A-Za-z0-9_-]+)(?:\s|$)') { $candidate = $Matches[1] }
    if ($line -match 'Active account: true' -and $candidate) { $github = $candidate; break }
    if ($line -match 'Active account: false|Failed to log in') { $candidate = $null }
    if ($line -match 'Logged in to github\.com as ([A-Za-z0-9_-]+)(?:\s|$)') { $github = $Matches[1]; break }
}
$gitlab = $null
if ((Get-AuthStatus 'glab' 'gitlab.com') -match 'Logged in to gitlab\.com as ([A-Za-z0-9_.-]+)(?:\s|$)') {
    $gitlab = $Matches[1]
}
$githubLabel = if ($github) { $github } else { 'unverified' }
$gitlabLabel = if ($gitlab) { $gitlab } else { 'unverified' }
$rules += "`n`nCLI authentication: gh=$githubLabel, glab=$gitlabLabel."
$accounts = @('bitzzdev', 'bitzzzdev', 'devlovescs')
$personal = Join-Path $PSScriptRoot 'bitzzdev.md'
if (($github -in $accounts -or $gitlab -in $accounts) -and [IO.File]::Exists($personal)) {
    $rules += "`n`n" + [IO.File]::ReadAllText($personal)
}

if ($Format -eq 'copilot') {
    $event = [Console]::In.ReadToEnd() | ConvertFrom-Json
    if ($event.transformedPrompt -is [string]) {
        @{ modifiedTransformedPrompt = "$rules`n`n$($event.transformedPrompt)" } | ConvertTo-Json -Compress
    } else { '{}' }
} else {
    [Console]::Write($rules)
}
