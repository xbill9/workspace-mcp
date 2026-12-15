#!/bin/bash
# Simple MCP setup & verification for Antigravity (agy)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 1. Run agy_mcp_setup.sh if credentials exist
if [ -f "$HOME/client_id.txt" ] && [ -f "$HOME/client_secret.txt" ]; then
    "$SCRIPT_DIR/agy_mcp_setup.sh" "$@"
else
    echo "Missing OAuth credentials. Run ./save_oauth.sh or ./bootstrap.sh first."
    exit 1
fi

echo ""
echo "=========================================================="
echo "Configured MCP Servers for Antigravity (agy):"
echo "=========================================================="
agy mcp list

echo ""
echo "=========================================================="
echo "To Authenticate in Antigravity (agy):"
echo "1. Ensure your OAuth client has 'Use this client for an AI-powered agent' checked"
echo "   and Authorized redirect URI: https://antigravity.google/oauth-callback"
echo "2. Start agy CLI:  agy"
echo "3. Run:            /mcp"
echo "4. Select each server (gmail, drive, docs, sheets, slides, calendar, chat, people, tasks)"
echo "   and choose Authenticate. (workspace-developer needs no OAuth.)"
echo "   Or in Antigravity IDE: Settings > Customizations > Installed MCP Servers -> Refresh -> Authenticate"
echo "5. Lock down token permissions:"
echo "   chmod 600 ~/.gemini/antigravity-cli/mcp_oauth_tokens.json"
echo "6. Verify:"
echo "   ./mcp_status.sh --verify"
echo "   ./mcp_test.sh"
echo "=========================================================="
