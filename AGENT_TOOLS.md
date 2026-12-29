# Agent Tools

The coding agents and the command-line tools they rely on, as installed on the
maintainer's Mac (Apple Silicon) on 2026-12-30. `install.sh` deploys
configuration only; it does not install anything on this list.

The version column records what was running on that date. The commands install
the current release, not that version.

## Agents

| Tool | Version | Install |
| --- | --- | --- |
| Claude Code | 2.1.358 | `curl -fsSL https://claude.ai/install.sh \| bash` |
| Codex CLI | 0.180.0 | `curl -fsSL https://chatgpt.com/codex/install.sh \| sh` |
| Hermes Agent | 1.0.8 | `curl -fsSL https://hermes-agent.nousresearch.com/install.sh \| bash` |
| Gemini CLI | 0.53.0 | `npm install -g @google/gemini-cli` |
| Pi | 1.5.2 | `npm install -g @earendil-works/pi-coding-agent` |

## Search and analysis

`core/CLAUDE.md` and `core/codex/AGENTS.md` route work to these.

| Tool | Version | Install |
| --- | --- | --- |
| ripgrep (`rg`) | 15.2.0 | `brew install ripgrep` |
| fd | 10.4.2 | `brew install fd` |
| ast-grep | 0.51.0 | `brew install ast-grep` |
| Semgrep CE | 1.181.0 | `brew install semgrep` |
| mgrep | 0.1.13 | `npm install -g @mixedbread/mgrep` |

mgrep indexes remotely, so it stays off until a repository is approved for it.
Language servers have their own installer: see
[mcp/retrieval/README.md](mcp/retrieval/README.md).

## Documentation, writing and workflow

| Tool | Version | Install |
| --- | --- | --- |
| ctx7 (Context7 CLI) | 0.8.1 | `npm install -g ctx7` |
| Context7 MCP server | 4.4.4 | `npm install -g @upstash/context7-mcp` |
| zhtw-mcp | not reported | Release binary from [sysprog21/zhtw-mcp](https://github.com/sysprog21/zhtw-mcp), placed in `~/.local/bin` |
| OpenSpec | 1.7.0 | `npm install -g @fission-ai/openspec` |
| agent-browser | 0.33.1 | `npm install -g agent-browser` |
| ccusage | 20.0.19 | `npm install -g ccusage` |

`core/hooks/zhtw-gate.sh` does nothing when zhtw-mcp is absent.

## Prerequisites

| Tool | Version | Install |
| --- | --- | --- |
| GitHub CLI (`gh`) | 2.97.0 | `brew install gh` |
| uv | 0.13.1 | `brew install uv` |
| Node.js | 24.18.1 | Through [nvm](https://github.com/nvm-sh/nvm); the npm packages above belong to this Node version |
| jq | 1.7.1 | Included with macOS; `install.sh` needs it to merge an existing `settings.json` |
