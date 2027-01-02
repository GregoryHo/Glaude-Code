# Changelog

Personal development versions. Record future changes under Unreleased.

## Unreleased

- Auto-compact at about 400K tokens. The settings template computes it as
  40% of a 1M window, which assumes a 1M-context model; on a 200K model it
  fires near 80K. `install.sh` adds `model_auto_compact_token_limit = 400000`
  to `~/.codex/config.toml` unless the key is already set, leaving the rest
  of that file untouched. Codex ignores values above 90% of the model's
  window.
- Sync the settings template back from the live config: attribution off,
  `fable` advisor, per-model effort, 24-hour time, auto-mode allow and deny
  rules, and two community plugins. Drop `Write`, `Edit`, `Bash` and
  `WebFetch` from the allow list. Machine-local entries stay out: LSP
  permissions (written by the retrieval installer), the auto-mode
  environment, directory marketplaces and the status line.
- `install.sh` adds only missing settings to an existing `settings.json`
  instead of replacing it, and carries over an existing
  `agent-system:workspace-policy` block in `CLAUDE.md` and `AGENTS.md`. It no
  longer writes `~/.claude/mcp-config.json`, which Claude Code does not read;
  an existing copy is left in place.
- Add `AGENT_TOOLS.md`, the list of agent tools with install commands.
- Remove `mcp/CONTEXT7_SETUP.md`, a machine-specific setup record. Context7
  setup stays in `mcp/MCP_Context7.md`, using `CONTEXT7_API_KEY`.
- Remove the unused Archon, Magic, Morphllm, Selenium, Sequential and Serena
  MCP servers: their guides, install configs, installer entries and README
  sections. The `recommend code-review` preset goes too, since it listed only
  removed servers. Servers already in `~/.claude.json` are left alone;
  `status` shows them as unknown and `remove` still removes them.

## 0.2.0 — 2026-10-21

- Share explicit question-dependent retrieval routing across Claude and Codex,
  including positive mgrep selection for approved semantic queries, scoped
  fallbacks, LSP evidence limits, and local Semgrep CE operation.
- Disable the legacy mgrep plugin in the settings template, matching local policy.
- Add macOS retrieval `doctor`, `install`, and `configure` commands and an optional
  `install.sh` entry point. Build a fixed bridge commit locally; discover native
  servers and generate machine-local paths instead of copying another Mac's paths.
- Merge host configuration with conflict review, private backups, and atomic
  writes. Preserve unrelated MCP entries and permissions; configure only selected
  installed language servers with lazy startup and read-only retrieval access.

See [retrieval installation](mcp/retrieval/README.md) for requirements and limits.
