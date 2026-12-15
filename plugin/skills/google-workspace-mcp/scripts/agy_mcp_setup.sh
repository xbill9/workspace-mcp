#!/bin/bash
# Register the Google Workspace MCP servers (plus workspace-developer) in
# Antigravity (~/.gemini/config/mcp_config.json).
#
#   agy_mcp_setup.sh [server ...]   (default: all 9 Workspace servers + workspace-developer)
#
# Reads the OAuth client from ~/client_id.txt and ~/client_secret.txt (see save_oauth.sh
# or bootstrap.sh). Sets ~/.gemini/config/mcp_config.json to mode 600.

set -euo pipefail

if ! command -v jq > /dev/null 2>&1; then
    echo "Error: jq is required. Install jq and re-run."
    exit 1
fi

if [ ! -f "$HOME/client_id.txt" ] || [ ! -f "$HOME/client_secret.txt" ]; then
    echo "Missing OAuth client. Run ./save_oauth.sh or ./bootstrap.sh first."
    exit 1
fi

CLIENT_ID=$(tr -d '[:space:]' < "$HOME/client_id.txt")
CLIENT_SECRET=$(tr -d '[:space:]' < "$HOME/client_secret.txt")

ALL_SERVERS="gmail drive docs sheets slides calendar chat people tasks workspace-developer"
if [ "$#" -gt 0 ]; then
    TARGETS=("$@")
else
    read -r -a TARGETS <<< "$ALL_SERVERS"
fi

server_url() {
    case "$1" in
        gmail)               echo "https://gmailmcp.googleapis.com/mcp/v1" ;;
        drive)               echo "https://drivemcp.googleapis.com/mcp/v1" ;;
        docs)                echo "https://docsmcp.googleapis.com/mcp/v1" ;;
        sheets)              echo "https://sheetsmcp.googleapis.com/mcp/v1" ;;
        slides)              echo "https://slidesmcp.googleapis.com/mcp/v1" ;;
        calendar)            echo "https://calendarmcp.googleapis.com/mcp/v1" ;;
        chat)                echo "https://chatmcp.googleapis.com/mcp/v1" ;;
        people)              echo "https://people.googleapis.com/mcp/v1" ;;
        tasks)               echo "https://tasksmcp.googleapis.com/mcp/v1" ;;
        workspace-developer) echo "https://workspace-developer.goog/mcp" ;;
        *)                   return 1 ;;
    esac
}

MCP_CONFIG="$HOME/.gemini/config/mcp_config.json"
mkdir -p "$(dirname "$MCP_CONFIG")"

if [ ! -f "$MCP_CONFIG" ]; then
    (umask 077; echo '{"mcpServers":{}}' > "$MCP_CONFIG")
fi

ADDED=()
for name in "${TARGETS[@]}"; do
    if ! url=$(server_url "$name"); then
        echo "Error: unknown server '$name'. Valid: $ALL_SERVERS" >&2
        exit 1
    fi
    TMP_FILE=$(mktemp)
    if [ "$name" = "workspace-developer" ]; then
        jq --arg name "$name" --arg url "$url" '
          .mcpServers = (.mcpServers // {}) |
          .mcpServers[$name] = {
            "serverUrl": $url
          }
        ' "$MCP_CONFIG" > "$TMP_FILE"
    else
        jq --arg name "$name" --arg url "$url" --arg cid "$CLIENT_ID" --arg csec "$CLIENT_SECRET" '
          .mcpServers = (.mcpServers // {}) |
          .mcpServers[$name] = {
            "serverUrl": $url,
            "oauth": { "clientId": $cid, "clientSecret": $csec }
          }
        ' "$MCP_CONFIG" > "$TMP_FILE"
    fi
    chmod 600 "$TMP_FILE"
    mv "$TMP_FILE" "$MCP_CONFIG"
    ADDED+=("$name")
done

chmod 600 "$MCP_CONFIG"

echo "Configured ${ADDED[*]} in $MCP_CONFIG (mode 600)."
echo ""
echo "Next steps:"
echo "  - In Antigravity CLI (agy): run /mcp and select Authenticate for each Workspace server."
echo "  - In Antigravity IDE/GUI: Settings > Customizations > Installed MCP Servers -> Refresh -> Authenticate."
echo "  - workspace-developer needs no OAuth sign-in."
echo "  - After signing in, lock down token permissions: chmod 600 ~/.gemini/antigravity-cli/mcp_oauth_tokens.json"
