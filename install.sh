#!/bin/bash

# Glaude-Code Installation Script
# This script deploys the configuration framework to ~/.claude/

set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}🚀 Installing Glaude-Code Configuration Framework${NC}"
echo "================================================"

# Check if running from correct directory
if [ ! -f "README.md" ] || [ ! -d "core" ]; then
    echo -e "${RED}Error: Please run this script from the Glaude-Code directory${NC}"
    exit 1
fi

mkdir -p ~/.claude

# Backups are scoped to the files this script actually writes.
# A full `cp -r ~/.claude` would copy gigabytes of sessions, jobs and plugins.
BACKUP_DIR=~/.claude.backup.$(date +%Y%m%d_%H%M%S)

backup_file() {
    local target="$1"
    local rel="${target#$HOME/.claude/}"
    [ "$rel" = "$target" ] && rel="${target#$HOME/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp "$target" "$BACKUP_DIR/$rel"
    echo "   📦 backed up to $BACKUP_DIR/$rel"
}

# Never overwrite silently: show what would change and let the user decide.
deploy_file() {
    local src="$1"
    local dest="$2"
    local name="${dest#$HOME/.claude/}"
    [ "$name" = "$dest" ] && name="~/${dest#$HOME/}"

    [ -f "$src" ] || return 0

    if [ ! -e "$dest" ]; then
        mkdir -p "$(dirname "$dest")"
        cp "$src" "$dest"
        echo "   ✓ $name deployed (new)"
        return 0
    fi

    if cmp -s "$src" "$dest"; then
        echo "   = $name unchanged"
        return 0
    fi

    echo ""
    echo -e "${YELLOW}⚠️  $name already exists and differs from this repository:${NC}"
    diff -u "$dest" "$src" | head -40 || true
    echo ""
    echo -e "${YELLOW}Overwrite $name? Your version is backed up first. (y/n)${NC}"
    read -r OVERWRITE_REPLY
    if [[ "$OVERWRITE_REPLY" =~ ^[Yy]$ ]]; then
        backup_file "$dest"
        cp "$src" "$dest"
        echo "   ✓ $name deployed"
    else
        echo "   ⏭️  kept your existing $name"
    fi
}

# A machine policy block in an instruction file belongs to another tool. The
# template does not have it, so carry it over instead of dropping it.
POLICY_START='## agent-system:workspace-policy:start'
POLICY_END='## agent-system:workspace-policy:end'

deploy_instructions() {
    local src="$1"
    local dest="$2"
    local policy merged

    if [ ! -f "$dest" ]; then
        deploy_file "$src" "$dest"
        return 0
    fi

    if ! policy=$(awk -v start="$POLICY_START" -v end="$POLICY_END" '
        $0 == start { if (seen++) bad = 1; inside = 1 }
        inside { print }
        $0 == end { if (!inside) bad = 1; inside = 0 }
        END { exit (bad || inside) }
    ' "$dest"); then
        echo -e "${RED}⚠️  $dest: expected one '$POLICY_START' line followed by one '$POLICY_END' line; kept your existing file${NC}"
        return 0
    fi

    if [ -z "$policy" ]; then
        deploy_file "$src" "$dest"
        return 0
    fi

    merged=$(mktemp)
    { cat "$src"; printf '\n%s\n' "$policy"; } > "$merged"
    deploy_file "$merged" "$dest"
    rm -f "$merged"
}

# Only add settings the existing file lacks. Existing values, including whole
# arrays such as permissions.allow, always win over the template.
deploy_settings() {
    local src="$1"
    local dest="$2"
    local merged

    if [ ! -e "$dest" ]; then
        deploy_file "$src" "$dest"
        return 0
    fi

    if ! command -v jq &> /dev/null; then
        echo -e "${RED}⚠️  jq is required to merge $dest; kept your existing file (install with: brew install jq)${NC}"
        return 0
    fi

    merged=$(mktemp)
    if ! jq -s 'if (.[1] | type) == "object" then .[1] * .[0] * .[1]
                else error("expected a JSON object") end' "$src" "$dest" > "$merged"; then
        echo -e "${RED}⚠️  could not merge $dest (see the jq error above); kept your existing file${NC}"
    elif jq -en --slurpfile old "$dest" --slurpfile new "$merged" '$old == $new' > /dev/null; then
        echo "   = ${dest#$HOME/.claude/} already has every template setting"
    else
        echo "   ${dest#$HOME/.claude/}: only missing settings are added, your values are kept"
        deploy_file "$merged" "$dest"
    fi
    rm -f "$merged"
}

# Deploy every file under a directory, preserving relative layout
deploy_dir() {
    local srcdir="$1"
    local destdir="$2"
    [ -d "$srcdir" ] || return 0

    # Collect first so the confirmation prompt keeps its own stdin
    local files=()
    local f
    while IFS= read -r f; do
        files+=("$f")
    done < <(find "$srcdir" -type f)

    [ ${#files[@]} -eq 0 ] && return 0

    local src
    for src in "${files[@]}"; do
        deploy_file "$src" "$destdir/${src#$srcdir/}"
    done
}

# Deploy core configuration files
echo -e "${GREEN}📄 Deploying core configuration files...${NC}"

deploy_instructions "core/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
deploy_settings "core/settings.json" "$HOME/.claude/settings.json"
deploy_file "core/personal-context.md" "$HOME/.claude/personal-context.md"

# Deploy always-loaded rules and output styles
if [ -d "core/rules" ] || [ -d "core/output-styles" ]; then
    echo -e "${GREEN}📚 Deploying rules and output styles...${NC}"
    deploy_dir "core/rules" "$HOME/.claude/rules"
    deploy_dir "core/output-styles" "$HOME/.claude/output-styles"
fi

# Deploy hook scripts referenced by settings.json
if [ -d "core/hooks" ]; then
    echo -e "${GREEN}🪝 Deploying hooks...${NC}"
    deploy_dir "core/hooks" "$HOME/.claude/hooks"
    chmod +x "$HOME/.claude/hooks/"*.sh 2>/dev/null || true
fi

# Codex reads the same guidelines from AGENTS.md; skip unless Codex is set up
if [ -d "$HOME/.codex" ]; then
    echo -e "${GREEN}🧭 Deploying Codex AGENTS.md...${NC}"
    deploy_instructions "core/codex/AGENTS.md" "$HOME/.codex/AGENTS.md"

    # config.toml holds machine-local trust and notify entries, so only add
    # the auto-compact threshold and leave an existing value alone.
    CODEX_CONFIG="$HOME/.codex/config.toml"
    CODEX_COMPACT_LINE="model_auto_compact_token_limit = 400000"
    if [ -f "$CODEX_CONFIG" ] && grep -Eq '^[[:space:]]*model_auto_compact_token_limit[[:space:]]*=' "$CODEX_CONFIG"; then
        echo "   = ~/.codex/config.toml already sets model_auto_compact_token_limit, kept"
    elif [ -f "$CODEX_CONFIG" ]; then
        backup_file "$CODEX_CONFIG"
        # Top-level keys must precede the first [table], so prepend
        CODEX_CONFIG_TMP=$(mktemp)
        { echo "$CODEX_COMPACT_LINE"; cat "$CODEX_CONFIG"; } > "$CODEX_CONFIG_TMP"
        cat "$CODEX_CONFIG_TMP" > "$CODEX_CONFIG"
        rm -f "$CODEX_CONFIG_TMP"
        echo "   ✓ ~/.codex/config.toml: added $CODEX_COMPACT_LINE"
    else
        echo "$CODEX_COMPACT_LINE" > "$CODEX_CONFIG"
        echo "   ✓ ~/.codex/config.toml created with $CODEX_COMPACT_LINE"
    fi
fi

# Deploy agents if directory exists
if [ -d "agents" ] && [ "$(ls -A agents)" ]; then
    echo -e "${GREEN}🤖 Deploying custom agents...${NC}"
    deploy_dir "agents" "$HOME/.claude/agents"
fi

if [ -d "$BACKUP_DIR" ]; then
    echo -e "${YELLOW}📦 Replaced files were backed up to $BACKUP_DIR${NC}"
fi

# Check if user wants to install MCP servers
echo ""
echo -e "${YELLOW}📋 MCP Server Configuration${NC}"
echo -e "MCP servers extend Claude Code with additional capabilities."
echo ""
echo -e "${YELLOW}Would you like to configure MCP servers? (y/n)${NC}"
read -r INSTALL_MCP

if [[ "$INSTALL_MCP" =~ ^[Yy]$ ]]; then
    # Check if Python is available
    if command -v python3 &> /dev/null; then
        # Make installer executable
        chmod +x mcp/install_mcp.py
        
        echo ""
        python3 mcp/install_mcp.py list
        
        echo ""
        echo -e "${YELLOW}Enter server names to install (space-separated), or press Enter to skip:${NC}"
        echo -e "${GREEN}Example: context7 sequential-thinking${NC}"
        echo -n "> "
        read -r MCP_CHOICE
        
        if [ -z "$MCP_CHOICE" ]; then
            echo "   ⏭️  Skipping MCP server installation"
            echo "   ℹ️  You can install servers later with: python3 mcp/install_mcp.py install <server-name>"
        else
            # Install specific servers
            echo -e "${GREEN}📦 Installing selected MCP servers...${NC}"
            python3 mcp/install_mcp.py install $MCP_CHOICE
        fi
    else
        echo -e "${RED}⚠️  Python 3 is required for MCP installation${NC}"
        echo "   Manual installation: python3 mcp/install_mcp.py install <server-name>"
    fi
else
    echo "   ⏭️  Skipping MCP configuration"
    echo "   ℹ️  You can configure servers later with: python3 mcp/install_mcp.py"
fi

# Local retrieval LSPs have their own build and machine-local server map.
echo ""
echo "Set up local retrieval LSPs for Claude Code / Codex? (y/N)"
read -r INSTALL_RETRIEVAL
if [[ "$INSTALL_RETRIEVAL" =~ ^[Yy]$ ]]; then
    RETRIEVAL_PYTHON="${GLAUDE_PYTHON:-python3}"
    if ! "$RETRIEVAL_PYTHON" -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null; then
        echo "Python 3.11+ is required. Install with: brew install python"
        echo "Then run: python3 mcp/retrieval/installer.py doctor"
        exit 2
    fi
    if ! "$RETRIEVAL_PYTHON" mcp/retrieval/installer.py doctor; then
        echo "Doctor reports missing installation/dependencies; review the commands above."
    fi
    echo "Languages (comma-separated; Enter = detected; all = all six):"
    echo "typescript (= JS/TS), python, rust, go, kotlin, swift"
    read -r RETRIEVAL_LANGUAGES
    RETRIEVAL_ARGS=()
    if [ -n "$RETRIEVAL_LANGUAGES" ]; then
        RETRIEVAL_ARGS+=(--languages "$RETRIEVAL_LANGUAGES")
    fi
    echo "Install missing language/build dependencies? (y/N)"
    read -r RETRIEVAL_DEPENDENCIES
    if [[ "$RETRIEVAL_DEPENDENCIES" =~ ^[Yy]$ ]]; then
        RETRIEVAL_ARGS+=(--install-missing)
    fi
    "$RETRIEVAL_PYTHON" mcp/retrieval/installer.py install "${RETRIEVAL_ARGS[@]}"
    echo "Host: claude, codex, or both (Enter = both):"
    read -r RETRIEVAL_HOST
    "$RETRIEVAL_PYTHON" mcp/retrieval/installer.py configure --host "${RETRIEVAL_HOST:-both}"
fi

# Final summary
echo ""
echo -e "${GREEN}✅ Installation Complete!${NC}"
echo ""
echo "Configuration deployed to: ~/.claude/"
echo "MCP services available at: $(pwd)/mcp/"
echo ""
echo "Next steps:"
echo "1. Review ~/.claude/CLAUDE.md for your global instructions"
echo "2. Configure API keys for MCP servers that require them:"
echo "   - Notion: export NOTION_TOKEN='your-key'"
echo "   - Magic: export TWENTYFIRST_API_KEY='your-key'"
echo "   - MorphLLM: export MORPH_API_KEY='your-key'"
echo "3. Manage MCP servers: python3 mcp/install_mcp.py [list|install|remove|status]"
echo ""
echo -e "${YELLOW}💡 Tip: Restart Claude Code after installing MCP servers${NC}"
