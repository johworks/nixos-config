# Codex state

Codex saves preferences and OAuth metadata in its writable config. Quit it before activating Home Manager changes to avoid concurrent settings writes. Preserve its managed-field journal, `~/.codex/nix-managed-mcp-servers.json`, when migrating the config so removed declarations can still be reconciled. A declared nested value is owned as a whole.

When adopting a manually added MCP server with the same name, remove conflicting connection fields such as an old `url` before declaring `command`. Playwright's existing per-tool approval overrides take precedence over the declared server default. Browser access covers pages and browser state. Native desktop interaction requires a separate tool.
