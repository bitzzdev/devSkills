def old:
  (.command? // "") as $name |
  ($name | type) == "string" and
  (($name | endswith(" __devsk_supervisor_hook")) or
  ($name | IN("devsk mcp watch", "devsk mcp notify", "devsk block-push", "devsk verify --changed", "devsk scan ${file}")));
if (.hooks | type) == "object" then
  .hooks |= with_entries(
    if (.value | type) == "array" then
      .value |= map(select(old | not) |
        if (.hooks? | type) == "array" and any(.hooks[]; old) then
          .hooks |= map(select(old | not)) | select(.hooks | length > 0)
        else . end) | select(.value | length > 0)
    else . end)
else . end |
if .mcpServers.devsk.command? == "python3" and
   any(.mcpServers.devsk.args[]?; type == "string" and endswith("/mcp-server/server.py"))
then del(.mcpServers.devsk) else . end
