function ConvertTo-CodexTomlText([string]$Text) {
    return $Text.Replace('\', '\\').Replace('"', '\"').Replace("`r", '\r').Replace("`n", '\n').Replace("`t", '\t')
}

function Set-CodexDeveloperInstructions([string]$Path, [string]$Rules) {
    $config = Read-Text $Path
    $begin = '<!-- BEGIN DEVSKILLS DEVELOPER INSTRUCTIONS -->'
    $finish = '\n<!-- END DEVSKILLS DEVELOPER INSTRUCTIONS -->\n\n'
    $managed = (ConvertTo-CodexTomlText ($begin + "`n" + $Rules.TrimEnd())) + $finish
    $triple = '"""'
    $key = @'
(?:developer_instructions|"developer_instructions"|'developer_instructions')
'@
    $stringPattern = @'
\G(?:"""(?:\\.|(?!""")[^\\])*"{3,5}|'''(?:(?!''').)*'{3,5}|"(?!["]{2})(?:\\.|[^"\\\r\n])*"|'(?!'')[^'\r\n]*')
'@
    $string = New-Object Text.RegularExpressions.Regex($stringPattern, [Text.RegularExpressions.RegexOptions]::Singleline)
    $legacy = @'
(?<legacy>^[ \t]*\[mcp_servers\.devsk\][ \t\r]*\n[ \t]*command[ \t]*=[ \t]*"python3"[ \t\r]*\n[ \t]*args[ \t]*=[ \t]*\["[^"\r\n]*mcp-server[/\\]+server\.py"\][ \t\r]*\n(?:[ \t]*startup_timeout_sec[ \t]*=[ \t]*60[ \t\r]*\n)?)(?=(?:[ \t\r]*(?:\#[^\n]*)?\n)*(?:[ \t]*\[|\z))
'@
    $cleanup = '(?ms)' + $legacy + '|' + $stringPattern.Substring(2) + '|#[^\r\n]*'
    $config = [regex]::Replace($config, $cleanup, [Text.RegularExpressions.MatchEvaluator] {
        param($match)
        if ($match.Groups['legacy'].Success) { return '' }
        return $match.Value
    })
    $assignment = '^[ \t]*' + $key + '[ \t]*=[ \t]*'
    $rootLine = $true
    $depth = 0
    for ($pos = 0; $pos -lt $config.Length; $pos++) {
        $char = $config[$pos]
        if ($char -eq "`n") { $rootLine = $true; continue }
        if ($char -eq ' ' -or $char -eq "`t" -or $char -eq "`r") { continue }
        if ($char -eq '#') {
            $newline = $config.IndexOf("`n", $pos)
            if ($newline -eq -1) { break }
            $pos = $newline - 1
            continue
        }
        if ($rootLine -and !$depth) {
            $tail = $config.Substring($pos)
            if ($char -eq '[') {
                if ($tail -match ('^\[\[?[ \t]*' + $key + '[ \t]*[.\]]')) { throw "Conflicting developer_instructions table in $Path." }
                break
            }
            $field = [regex]::Match($tail, $assignment)
            if ($field.Success) {
                $start = $pos + $field.Length
                $value = $string.Match($config, $start)
                if (!$value.Success) { throw "Expected a developer_instructions string in $Path." }
                $quote = $value.Value[0]
                $width = if ($value.Value.StartsWith(([string]$quote * 3))) { 3 } else { 1 }
                $user = $value.Value.Substring($width, $value.Length - 2 * $width)
                if ($width -eq 3) { $user = $user -replace '^\r?\n', '' }
                if ($quote -eq "'") { $user = ConvertTo-CodexTomlText $user }
                if ($user.StartsWith($begin, [StringComparison]::Ordinal)) {
                    $end = $user.IndexOf($finish, [StringComparison]::Ordinal)
                    if ($end -lt 0) { throw "Invalid DevSkills instructions marker in $Path." }
                    $user = $user.Substring($end + $finish.Length)
                }
                $replacement = $triple + $managed + $user + $triple
                Write-Text $Path ($config.Substring(0, $start) + $replacement + $config.Substring($start + $value.Length))
                return
            }
            if ($tail -match '^"[^"\r\n]*\\[^"\r\n]*"[ \t]*[.=]' -or $tail -match ('^' + $key + '[ \t]*\.')) {
                throw "Cannot safely update developer_instructions in $Path."
            }
        }

        $rootLine = $false
        if ($char -eq '"' -or $char -eq "'") {
            $value = $string.Match($config, $pos)
            if (!$value.Success) { throw "Unterminated TOML string in $Path." }
            $pos += $value.Length - 1
        } elseif ($char -eq '[' -or $char -eq '{') { $depth++ }
        elseif ($char -eq ']' -or $char -eq '}') { $depth-- }
    }

    Write-Text $Path ("developer_instructions = " + $triple + $managed + $triple + "`n" + $config)
}
