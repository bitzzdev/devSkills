param([string]$Format, [string]$GlobalRules)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
if (![IO.File]::Exists($GlobalRules)) { exit 0 }
$rules = "FOLLOW THESE RULES`n`n" + [IO.File]::ReadAllText($GlobalRules)
if ($Format -eq 'copilot') {
    $event = [Console]::In.ReadToEnd() | ConvertFrom-Json
    if ($event.transformedPrompt -is [string]) {
        @{ modifiedTransformedPrompt = "$rules`n`n$($event.transformedPrompt)" } | ConvertTo-Json -Compress
    } else { '{}' }
} else {
    [Console]::Write($rules)
}
