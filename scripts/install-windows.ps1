# Native Windows shell installer, launched by install.cmd.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$UserHome = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
$DryRun = $env:DEVS_DRY -eq '1'
$BeginRules = '<!-- BEGIN SHARED SKILLS INSTRUCTIONS -->'
$EndRules = '<!-- END SHARED SKILLS INSTRUCTIONS -->'
$Utf8 = New-Object System.Text.UTF8Encoding($false)

function Get-Root([string]$Override, [string]$Default) {
    if ($Override -and [IO.Path]::IsPathRooted($Override)) { return $Override }
    return $Default
}
$Config = Get-Root $env:XDG_CONFIG_HOME (Join-Path $UserHome '.config')
$Roots = @{
    home = $UserHome
    config = $Config
    codex = (Get-Root $env:CODEX_HOME (Join-Path $UserHome '.codex'))
    claude = (Get-Root $env:CLAUDE_CONFIG_DIR (Join-Path $UserHome '.claude'))
    pi = (Get-Root $env:PI_CODING_AGENT_DIR (Join-Path $UserHome '.pi/agent'))
    gemini = (Join-Path (Get-Root $env:GEMINI_CLI_HOME $UserHome) '.gemini')
    copilot = (Get-Root $env:COPILOT_HOME (Join-Path $UserHome '.copilot'))
}
$SkillRoots = @{
    shared = (Join-Path $UserHome '.agents/skills')
    claude = (Join-Path $Roots.claude 'skills')
    opencode = (Join-Path $Config 'opencode/skills')
    pi = (Join-Path $Roots.pi 'skills')
    gemini = (Join-Path $Roots.gemini 'skills')
    copilot = (Join-Path $Roots.copilot 'skills')
    kiro = (Join-Path $UserHome '.kiro/skills')
    cursor = (Join-Path $UserHome '.cursor/skills')
    windsurf = (Join-Path $UserHome '.codeium/windsurf/skills')
}

function Test-Link([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    return $item -and (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
}
function Read-Text([string]$Path) {
    if (Test-Link $Path) { throw "Refusing to modify a linked file: $Path" }
    if ([IO.File]::Exists($Path)) { return [IO.File]::ReadAllText($Path) }
    return ''
}
function Write-NativeFile([string]$Path, [byte[]]$Data) {
    if (Test-Link $Path) { throw "Refusing to modify a linked file: $Path" }
    if ([IO.Directory]::Exists($Path)) { throw "Expected a file at $Path" }
    if ([IO.File]::Exists($Path) -and
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path)) -eq [Convert]::ToBase64String($Data)) { return }
    if ($DryRun) { Write-Host "would-write: $Path"; return }
    $directory = Split-Path -Parent $Path
    [void][IO.Directory]::CreateDirectory($directory)
    $temporary = Join-Path $directory ('.devskills.' + [Guid]::NewGuid().ToString('N'))
    try {
        [IO.File]::WriteAllBytes($temporary, $Data)
        if ([IO.File]::Exists($Path)) {
            [IO.File]::Replace($temporary, $Path, $temporary + '.bak')
            [IO.File]::Delete($temporary + '.bak')
        } else { [IO.File]::Move($temporary, $Path) }
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
    Write-Host "write: $Path"
}
function Write-Text([string]$Path, [string]$Text) {
    Write-NativeFile $Path ($Utf8.GetBytes($Text))
}

$Rules = [IO.File]::ReadAllText((Join-Path $Root 'rules/AGENTS.md')).TrimEnd()
$Section = "$BeginRules`n$Rules`n$EndRules"

function Install-Rule([string]$Path, [string]$Format) {
    $text = Read-Text $Path
    $starts = [Regex]::Matches($text, [Regex]::Escape($BeginRules)).Count
    $ends = [Regex]::Matches($text, [Regex]::Escape($EndRules)).Count
    if ($starts -ne $ends -or $starts -gt 1) { throw "Invalid rule markers: $Path" }
    if ($starts) {
        $first = $text.IndexOf($BeginRules)
        $last = $text.IndexOf($EndRules)
        if ($last -lt $first) { throw "Invalid rule markers: $Path" }
        $text = $text.Substring(0, $first) + $Section + $text.Substring($last + $EndRules.Length)
    } else {
        if ($text) { $text = $text.TrimEnd("`r", "`n") + "`n`n" }
        $text += $Section + "`n"
    }
    if ($text -notmatch '^---\r?\n') {
        if ($Format -eq 'kiro') { $text = "---`ninclusion: always`n---`n`n" + $text }
    }
    Write-Text $Path $text
}

function Add-AiderRule([string]$Rule) {
    $path = Join-Path $UserHome '.aider.conf.yml'
    $text = Read-Text $path
    if ($text.Contains($Rule) -or $text.Contains($Rule.Replace('\', '\\'))) { return }
    $entry = '- ' + (ConvertTo-Json $Rule -Compress)
    $fields = [Regex]::Matches($text, '(?m)^read:[ \t]*(?<value>[^\r\n]*)')
    if ($fields.Count -eq 0 -and $text -notmatch '(?m)^(---|\.\.\.|[{\[%])') {
        if ($text) { $text = $text.TrimEnd("`r", "`n") + "`n" }
        Write-Text $path ($text + "read:`n  $entry`n")
        return
    }
    if ($fields.Count -eq 1) {
        $match = $fields[0]
        $value = $match.Groups['value'].Value.Trim()
        $end = $match.Index + $match.Length
        if (!$value -or $value.StartsWith('#')) {
            $tail = $text.Substring($end)
            $next = [Regex]::Match($tail, '(?m)^[ \t]*[^ \t#\r\n].*$')
            $indent = '  '
            if ($next.Success -and $next.Value -match '^([ \t]*)-[ \t]+') { $indent = $Matches[1] }
            elseif ($next.Success -and $next.Value -match '^[ \t]') { Write-Warning "Add $Rule to read in $path."; return }
            Write-Text $path ($text.Substring(0, $end) + "`n$indent$entry" + $tail)
            return
        }
        if ($value -match '^[A-Za-z0-9_./~ -]+$') {
            $old = ConvertTo-Json $value -Compress
            Write-Text $path ($text.Substring(0, $match.Index) + "read:`n  - $old`n  $entry" + $text.Substring($end))
            return
        }
    }
    Write-Warning "Add $Rule to read in $path using its existing YAML format."
}

function Add-KiloRule([string]$Rule) {
    $parent = Split-Path -Parent $Rule
    $path = Join-Path $parent 'kilo.jsonc'
    foreach ($name in @('kilo.jsonc', 'kilo.json', 'config.json')) {
        $candidate = Join-Path $parent $name
        if ([IO.File]::Exists($candidate)) { $path = $candidate; break }
    }
    $text = Read-Text $path
    if (!$text) { $text = "{}`n" }
    $parts = @([Regex]::Matches($text, '//[^\r\n]*|/\*[\s\S]*?\*/|"(?:\\.|[^"\\])*"|[^\s]') |
        Where-Object { $_.Value -notmatch '^//|^/\*' })
    if ($parts.Count -lt 2 -or $parts[0].Value -ne '{' -or $parts[-1].Value -ne '}') {
        Write-Warning "Add $Rule to instructions in $path."
        return
    }
    $entry = ConvertTo-Json $Rule -Compress
    $depth = 0
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $symbol = $parts[$i].Value
        if ($depth -eq 1 -and $symbol -eq '"instructions"' -and $parts[$i+1].Value -eq ':') {
            if ($parts[$i+2].Value -ne '[') { Write-Warning "Add $Rule to instructions in $path."; return }
            $j = $i + 3
            while ($j -lt $parts.Count -and $parts[$j].Value -ne ']') {
                if ($parts[$j].Value -eq $entry) { return }
                $j++
            }
            if ($j -eq $parts.Count) { Write-Warning "Add $Rule to instructions in $path."; return }
            $offset = $parts[$i+2].Index + 1
            $comma = if ($j -eq $i + 3) { '' } else { ',' }
            Write-Text $path ($text.Substring(0, $offset) + "`n    $entry$comma`n" + $text.Substring($offset))
            return
        }
        if ($symbol -in '{', '[') { $depth++ }
        if ($symbol -in '}', ']') { $depth-- }
    }
    $offset = $parts[0].Index + 1
    $comma = if ($parts[1].Value -eq '}') { '' } else { ',' }
    Write-Text $path ($text.Substring(0, $offset) + "`n  ""instructions"": [$entry]$comma`n" + $text.Substring($offset))
}

function Get-Digest([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Remove-OwnedFile([string]$Path) {
    if ($DryRun) { Write-Host "would-retire: $Path"; return }
    [IO.File]::Delete($Path)
    Write-Host "retire: $Path"
}

$Known = @{}
foreach ($line in Get-Content -LiteralPath (Join-Path $PSScriptRoot 'retired-skills.tsv')) {
    $name, $markdown, $json = $line.Split('|')
    if (!$Known.ContainsKey($name)) { $Known[$name] = @{ Markdown = @(); Json = @() } }
    $Known[$name].Markdown += $markdown
    $Known[$name].Json += $json
}
$Skills = @(Get-ChildItem -LiteralPath (Join-Path $Root 'skills') -Directory |
    Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') })
if (!$Skills.Count) { throw 'No native skills found.' }

function Install-Skill([string]$Source, [string]$Destination) {
    $Destination = [IO.Path]::GetFullPath($Destination)
    $manifest = Join-Path $Destination '.devskills-files'
    if ((Test-Link $Destination) -or (Test-Link $manifest) -or
        (Test-Path -LiteralPath (Join-Path $Destination '.git'))) { return }
    $previous = @{}
    if ([IO.File]::Exists($manifest)) {
        foreach ($line in Get-Content -LiteralPath $manifest) {
            $checksum, $relative = $line.Split('|', 2)
            if ($relative -notmatch '^\./[^/\\]' -or $relative -match '(^|[/\\])\.\.([/\\]|$)' -or $relative.Contains('\')) {
                throw "Invalid skill path in $manifest"
            }
            $file = Join-Path $Destination $relative
            if ((Test-Link $file) -or ![IO.File]::Exists($file) -or (Get-Digest $file) -ne $checksum) {
                Write-Host "keep locally changed skill: $Destination"
                return
            }
            $previous[$relative] = $checksum
        }
    } elseif ([IO.Directory]::Exists($Destination)) {
        $existing = @(Get-ChildItem -LiteralPath $Destination -Force)
        $old = Join-Path $Destination 'SKILL.md'
        $name = Split-Path -Leaf $Source
        if ($existing.Count -ne 1 -or ![IO.File]::Exists($old) -or (Test-Link $old)) {
            Write-Host "keep existing skill: $Destination"
            return
        }
        $checksum = Get-Digest $old
        if ($checksum -ne (Get-Digest (Join-Path $Source 'SKILL.md')) -and
            (!$Known.ContainsKey($name) -or $checksum -notin $Known[$name].Markdown)) {
            Write-Host "keep existing skill: $Destination"
            return
        }
        $previous['./SKILL.md'] = $checksum
    }
    $planned = @{}
    foreach ($item in Get-ChildItem -LiteralPath $Source -File -Recurse) {
        $relative = './' + $item.FullName.Substring($Source.Length + 1).Replace('\', '/')
        $target = Join-Path $Destination $relative
        $parent = Split-Path -Parent ([IO.Path]::GetFullPath($target))
        while ($parent -ne $Destination) {
            if (Test-Link $parent) { throw "Refusing to modify a linked directory: $parent" }
            $parent = Split-Path -Parent $parent
        }
        if ((Test-Link $target) -or ([IO.File]::Exists($target) -and !$previous.ContainsKey($relative) -and
            (Get-Digest $target) -ne (Get-Digest $item.FullName))) {
            Write-Host "keep locally changed skill: $Destination"
            return
        }
        $planned[$relative] = $item.FullName
    }
    $contents = foreach ($relative in $planned.Keys | Sort-Object) {
        Write-NativeFile (Join-Path $Destination $relative) ([IO.File]::ReadAllBytes($planned[$relative]))
        '{0}|{1}' -f (Get-Digest $planned[$relative]), $relative
    }
    foreach ($relative in $previous.Keys) {
        if (!$planned.ContainsKey($relative)) { Remove-OwnedFile (Join-Path $Destination $relative) }
    }
    Write-Text $manifest (($contents -join "`n") + "`n")
}

$Targets = foreach ($line in Get-Content -LiteralPath (Join-Path $Root 'rules/targets.tsv')) {
    ,$line.Split('|')
}
$Selected = @($env:DEVS_AGENTS -split ' ' | Where-Object { $_ })
foreach ($name in $Selected) {
    if (!($Targets | Where-Object { $_[0] -eq $name })) { throw "Unknown agent: $name" }
}
$Main = $env:DEVS_MAIN -eq '1'
$Personal = $env:DEVS_PERSONAL -ne '0'
if ($Main -and 'codex' -notin $Selected) { throw '--main requires --agent codex.' }
if ($Main -and !$Personal) { throw '--main requires the Bitzzdev personal rules.' }

. (Join-Path $PSScriptRoot 'install-dev-agents.ps1')
if (!$Selected.Count -or 'codex' -in $Selected) {
    . (Join-Path $PSScriptRoot 'codex-developer-instructions.ps1')
    $codexRules = if ($Main) { Get-DevAgentBody } else { $Rules }
    Set-CodexDeveloperInstructions (Join-Path $Roots.codex 'config.toml') $codexRules
}

$PersonalPath = Join-Path $Config 'agent-skills/bitzzdev.md'
if ($Personal) {
    Write-NativeFile $PersonalPath ([IO.File]::ReadAllBytes((Join-Path $Root 'rules/bitzzdev.md')))
} elseif ([IO.File]::Exists($PersonalPath) -or (Test-Link $PersonalPath)) {
    Write-Text $PersonalPath ''
}
. (Join-Path $PSScriptRoot 'install-prompt-hooks.ps1')
$DestinationRoots = @($SkillRoots.shared)
foreach ($row in $Targets) {
    $agent, $base, $relative, $skill = $row
    if ($Selected.Count -and $agent -notin $Selected) { continue }
    $path = Join-Path $Roots[$base] $relative
    if ($agent -eq 'codex' -and [IO.File]::Exists((Join-Path $Roots.codex 'AGENTS.override.md'))) {
        $path = Join-Path $Roots.codex 'AGENTS.override.md'
    }
    Install-Rule $path $(if ($agent -eq 'kiro') { 'kiro' } else { '' })
    $DestinationRoots += $SkillRoots[$skill]
    if ($agent -eq 'cursor') { Write-Host "Cursor User Rules: paste $path into Cursor Settings > Rules > User Rules." }
    if ($agent -eq 'kilo') { Add-KiloRule $path }
    if ($agent -eq 'aider') { Add-AiderRule $path }
    if ($env:DEVS_PROMPT_HOOKS -ne '0' -and $agent -in @('codex', 'claude', 'copilot', 'opencode')) {
        Install-PromptHook $agent $path
    }
}
foreach ($row in Get-Content -LiteralPath (Join-Path $Root 'rules/dev-agents.tsv')) {
    $agent, $base, $relative, $kind = $row.Split('|')
    if ($Selected.Count -and $agent -notin $Selected) { continue }
    $path = Join-Path $Roots[$base] $relative
    $jsonPath = [IO.Path]::ChangeExtension($path, 'json')
    if ($agent -eq 'kiro' -and $env:DEVS_PERSONAL -ne '0' -and [IO.File]::Exists($jsonPath)) {
        Write-Host "keep existing Dev profile: $jsonPath"
        continue
    }
    Install-DevAgent $path $kind ($Personal -and !($agent -eq 'codex' -and $Main))
}
foreach ($destination in $DestinationRoots | Sort-Object -Unique) {
    if ((Test-Link $destination) -or (Test-Path -LiteralPath (Join-Path $destination '.git'))) { continue }
    foreach ($name in $Known.Keys) {
        $old = Join-Path $destination "$name.json"
        if ([IO.File]::Exists($old) -and !(Test-Link $old) -and (Get-Digest $old) -in $Known[$name].Json) {
            Remove-OwnedFile $old
        }
        $folder = Join-Path $destination $name
        $old = Join-Path $folder 'SKILL.md'
        if ($name -notin $Skills.Name -and !(Test-Link $folder) -and [IO.File]::Exists($old) -and
            !(Test-Link $old) -and
            (Get-Digest $old) -in $Known[$name].Markdown) {
            $count = @(Get-ChildItem -LiteralPath $folder -Force).Count
            $marker = Join-Path $folder '.devskills-files'
            $manifest = (Get-Digest $old) + '|./SKILL.md' + "`n"
            if ($count -eq 2 -and [IO.File]::Exists($marker) -and !(Test-Link $marker) -and
                [IO.File]::ReadAllText($marker) -eq $manifest) {
                Remove-OwnedFile $marker
            } elseif ($count -ne 1) {
                continue
            }
            Remove-OwnedFile $old
            if (!$DryRun) { [IO.Directory]::Delete($folder) }
        }
    }
    foreach ($skill in $Skills) {
        Install-Skill $skill.FullName (Join-Path $destination $skill.Name)
    }
}
