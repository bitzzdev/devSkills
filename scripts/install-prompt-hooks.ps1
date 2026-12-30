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
    try {
        $settings = if ($original) { ConvertFrom-Json -InputObject $original } else { [pscustomobject]@{} }
        if ($settings -isnot [pscustomobject]) { throw 'Expected an object.' }
        if (!$settings.PSObject.Properties['hooks']) {
            $settings | Add-Member -NotePropertyName hooks -NotePropertyValue ([pscustomobject]@{})
        }
        if ($settings.hooks -isnot [pscustomobject]) { throw 'Expected a hooks object.' }
        $event = $settings.hooks.PSObject.Properties['UserPromptSubmit']
        if ($event -and $event.Value -isnot [array]) { throw 'Expected a UserPromptSubmit array.' }
        $before = $settings | ConvertTo-Json -Depth 100 -Compress
        $groups = @(
            foreach ($group in $settings.hooks.UserPromptSubmit) {
                if ('DevSkills prompt rules' -notin $group.hooks.statusMessage) { $group; continue }
                $retained = @($group.hooks | Where-Object { $_.statusMessage -ne 'DevSkills prompt rules' })
                if ($retained.Count) { $group.hooks = $retained; $group }
            }
        )
    } catch {
        Write-Warning "Skipped $Agent prompt hook. Check the JSON in $destination."
        return
    }
    $invocation = "& '" + $helper.Replace("'", "''") + "' plain '" + $RulePath.Replace("'", "''") + "'"
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($invocation))
    $step = @{ type = 'command'; command = "powershell.exe -NoLogo -NoProfile -EncodedCommand $encoded"
        timeout = 12; statusMessage = 'DevSkills prompt rules' }
    if ($Agent -eq 'claude') { $step.shell = 'powershell' }
    $groups += [pscustomobject]@{ hooks = @($step) }
    $settings.hooks | Add-Member -Force -NotePropertyName UserPromptSubmit -NotePropertyValue $groups
    $after = $settings | ConvertTo-Json -Depth 100 -Compress
    if ($before -ne $after) { Write-Text $destination (($settings | ConvertTo-Json -Depth 100) + "`n") }
}
