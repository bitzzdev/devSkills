function New-HookCommand([string]$Script, [string[]]$Arguments, [string]$Label) {
    $values = @($Script) + $Arguments
    $quoted = foreach ($value in $values) { "'" + $value.Replace("'", "''") + "'" }
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes('& ' + ($quoted -join ' ')))
    return @{ type = 'command'; command = "powershell.exe -NoLogo -NoProfile -EncodedCommand $encoded"
        timeout = 12; statusMessage = $Label }
}

function Test-LegacyHook($Hook) {
    return $Hook.command -in @('devsk mcp watch', 'devsk mcp notify', 'devsk block-push', 'devsk verify --changed', 'devsk scan ${file}') -or
        $Hook.command -like '* __devsk_supervisor_hook'
}

function Set-ManagedHook($Hooks, [string]$Event, [string]$Label, $Entry) {
    $current = $Hooks.PSObject.Properties[$Event]
    if ($current -and $current.Value -isnot [array]) { throw "Expected a $Event array." }
    $groups = @(
        foreach ($group in $current.Value) {
            if (Test-LegacyHook $group) { continue }
            $removed = @($group.hooks | Where-Object { $_.statusMessage -eq $Label -or (Test-LegacyHook $_) })
            if (!$removed.Count) { $group; continue }
            $retained = @($group.hooks | Where-Object { $_.statusMessage -ne $Label -and !(Test-LegacyHook $_) })
            if ($retained.Count) { $group.hooks = $retained; $group }
        }
    )
    if ($Entry) { $groups += [pscustomobject]$Entry }
    if ($groups.Count) {
        $Hooks | Add-Member -Force -NotePropertyName $Event -NotePropertyValue $groups
    } elseif ($current) { $Hooks.PSObject.Properties.Remove($Event) }
}

function Install-PromptHook([string]$Agent, [string]$RulePath) {
    $files = Join-Path $PSScriptRoot 'prompt-hooks'
    $helper = Join-Path $Config 'agent-skills/devskills-prompt-rules.ps1'
    Write-NativeFile $helper ([IO.File]::ReadAllBytes((Join-Path $files 'devskills-prompt-rules.ps1')))
    if ($Agent -eq 'opencode') {
        Write-NativeFile (Join-Path $Config 'opencode/plugins/devskills-prompt-rules.js') `
            ([IO.File]::ReadAllBytes((Join-Path $files 'devskills-prompt-rules.js')))
        return
    }
    if ($Agent -eq 'copilot') {
        $step = @{ type = 'command'; exec = 'powershell.exe'; timeoutSec = 12
            args = @('-NoLogo', '-NoProfile', '-File', $helper, 'copilot', $RulePath) }
        $configFile = @{ version = 1; hooks = @{ userPromptTransformed = @($step) } }
        Write-Text (Join-Path $Roots.copilot 'hooks/devskills-prompt-rules.json') `
            (($configFile | ConvertTo-Json -Depth 20) + "`n")
        return
    }

    $destination = if ($Agent -eq 'codex') { Join-Path $Roots.codex 'hooks.json' }
                   else { Join-Path $Roots.claude 'settings.json' }
    $original = Read-Text $destination
    $settings = if ($original) { ConvertFrom-Json -InputObject $original } else { [pscustomobject]@{} }
    if ($settings -isnot [pscustomobject]) { throw "Expected an object in $destination." }
    $before = $settings | ConvertTo-Json -Depth 100 -Compress
    if (!$settings.PSObject.Properties['hooks']) {
        $settings | Add-Member -NotePropertyName hooks -NotePropertyValue ([pscustomobject]@{})
    }
    if ($settings.hooks -isnot [pscustomobject]) { throw "Expected a hooks object in $destination." }

    $legacy = $settings.mcpServers.devsk
    if ($legacy.command -eq 'python3' -and ($legacy.args | Where-Object { $_ -match '[/\\]mcp-server[/\\]server\.py$' })) {
        $settings.mcpServers.PSObject.Properties.Remove('devsk')
    }
    $step = New-HookCommand $helper @('plain', $RulePath) 'DevSkills prompt rules'
    if ($Agent -eq 'claude') { $step.shell = 'powershell' }
    Set-ManagedHook $settings.hooks 'UserPromptSubmit' 'DevSkills prompt rules' @{ hooks = @($step) }
    $guardGroup = $null
    if ($Agent -eq 'codex' -and $Personal) {
        $guard = Join-Path $Config 'agent-skills/devskills-ci-guard.ps1'
        Write-NativeFile $guard ([IO.File]::ReadAllBytes((Join-Path $files 'devskills-ci-guard.ps1')))
        Write-NativeFile (Join-Path $Config 'agent-skills/ci-command-patterns.txt') `
            ([IO.File]::ReadAllBytes((Join-Path $files 'ci-command-patterns.txt')))
        $guardGroup = @{ matcher = 'Bash'; hooks = @(New-HookCommand $guard @($PersonalPath) 'DevSkills CI guard') }
    }
    Set-ManagedHook $settings.hooks 'PreToolUse' 'DevSkills CI guard' $guardGroup
    $after = $settings | ConvertTo-Json -Depth 100 -Compress
    if ($before -ne $after) { Write-Text $destination (($settings | ConvertTo-Json -Depth 100) + "`n") }
}
