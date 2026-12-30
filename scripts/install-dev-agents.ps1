function Get-DevAgentBody {
    $prompt = [IO.File]::ReadAllText((Join-Path $Root 'rules/dev-agent.md'))
    $prompt += "`n## Shared rules from AGENTS.md`n`n" + [IO.File]::ReadAllText((Join-Path $Root 'rules/AGENTS.md'))
    $prompt += "`n## Personal rules from bitzzdev.md`n`n" + [IO.File]::ReadAllText((Join-Path $Root 'rules/bitzzdev.md'))
    return $prompt
}

function Install-DevAgent([string]$Destination, [string]$Kind, [bool]$Enabled) {
    $marker = '<!-- Managed by devSkills: Dev profile -->'
    if ((Test-Link $Destination) -or [IO.Directory]::Exists($Destination)) {
        Write-Host "keep existing Dev profile: $Destination"
        return
    }
    if ([IO.File]::Exists($Destination)) {
        if ($marker -cnotin [IO.File]::ReadAllLines($Destination)) {
            Write-Host "keep existing Dev profile: $Destination"
            return
        }
        if (!$Enabled) { Remove-OwnedFile $Destination; return }
    }
    if (!$Enabled) { return }

    $description = 'Implements and verifies software changes under the shared and Bitzzdev rules.'
    $prompt = Get-DevAgentBody
    if ($Kind -eq 'toml') {
        $text = "name = `"Dev`"`ndescription = `"$description`"`ndeveloper_instructions = '''`n$prompt'''`n"
    } elseif ($Kind -eq 'plain') {
        $text = $prompt
    } else {
        $frontmatter = switch ($Kind) {
            'named' { "name: dev`n" }
            'copilot' { "name: Dev`n" }
            'mode' { "mode: all`n" }
            'gemini' { "name: dev`nkind: local`n" }
            'antigravity' { "name: dev`nmainAgent: true`nsubagent: true`n" }
        }
        $text = "---`ndescription: $description`n${frontmatter}---`n`n$prompt"
        if ($Kind -eq 'template') { $text += "`n## Task`n`n" + '$ARGUMENTS' + "`n" }
    }
    Write-Text $Destination $text
}
