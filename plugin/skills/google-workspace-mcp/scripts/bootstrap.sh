#!/bin/bash

# One-command setup of the Google Workspace MCP servers for Antigravity (agy).
#
#   ./bootstrap.sh [client_secret.json] [--no-apis]
#
# 1. Enables the 9 Workspace APIs and 8 MCP services (needs gcloud auth).
# 2. Installs the OAuth client from the JSON file the console's
#    "Download JSON" button saves (default: newest ~/Downloads/client_secret_*.json).
#    The ID and secret go to ~/client_id.txt and ~/client_secret.txt (mode 600)
#    and are never printed.
# 3. Registers all 9 Workspace servers + workspace-developer in
#    ~/.gemini/config/mcp_config.json (agy_mcp_setup.sh).
# 4. Lists the configured servers with `agy mcp list`.
#
# One-time console steps it cannot do (no public API): the OAuth consent
# screen scopes, the OAuth client itself (with "Use this client for an
# AI-powered agent" ticked and redirect URI https://antigravity.google/oauth-callback),
# and the Chat app configuration. See references/console-setup.md.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

CLIENT_JSON=""
DO_APIS=1
for arg in "$@"; do
    case "$arg" in
        --no-apis) DO_APIS=0 ;;
        *) CLIENT_JSON="$arg" ;;
    esac
done

SERVERS="gmail drive docs sheets slides calendar chat people tasks workspace-developer"

# --- 1. APIs ---------------------------------------------------------------
if [ "$DO_APIS" = 1 ]; then
    if ! gcloud auth print-access-token > /dev/null 2>&1; then
        echo "gcloud auth expired or not found. Initializing login..."
        gcloud auth login || exit 1
    fi

    if [ -f "$HOME/project_id.txt" ]; then
        PROJECT_ID=$(cat "$HOME/project_id.txt")
    else
        read -r -p "Enter Project ID: " PROJECT_ID
        echo "$PROJECT_ID" > "$HOME/project_id.txt"
    fi
    gcloud config set project "$PROJECT_ID"

    echo "Enabling Workspace APIs and MCP services on $PROJECT_ID"
    gcloud services enable gmail.googleapis.com drive.googleapis.com \
        docs.googleapis.com sheets.googleapis.com slides.googleapis.com \
        calendar-json.googleapis.com chat.googleapis.com people.googleapis.com \
        tasks.googleapis.com \
        gmailmcp.googleapis.com drivemcp.googleapis.com docsmcp.googleapis.com \
        sheetsmcp.googleapis.com slidesmcp.googleapis.com \
        calendarmcp.googleapis.com chatmcp.googleapis.com tasksmcp.googleapis.com \
        --project="$PROJECT_ID" || exit 1
fi

# --- 2. OAuth client -------------------------------------------------------
if [ -z "$CLIENT_JSON" ]; then
    # ~/Downloads, or ChromeOS Downloads once shared with Linux
    # shellcheck disable=SC2012
    CLIENT_JSON=$(ls -t "$HOME"/Downloads/client_secret_*.json \
        /mnt/chromeos/MyFiles/Downloads/client_secret_*.json 2>/dev/null | head -1)
fi

if [ -n "$CLIENT_JSON" ]; then
    echo "Installing OAuth client from $CLIENT_JSON"
    python3 - "$CLIENT_JSON" "$HOME" <<'EOF' || exit 1
import json, os, sys
path, home = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as fh:
    data = json.load(fh)
client = data.get("web") or data.get("installed")
if not client or "client_id" not in client or "client_secret" not in client:
    sys.exit(f"Error: {path} is not an OAuth client JSON (no web/installed client).")
redirects = client.get("redirect_uris", [])
want = "https://antigravity.google/oauth-callback"
if "web" in data and want not in redirects:
    print(f"Warning: {want} is not an authorized redirect URI on this client.")
old = os.umask(0o077)
for name in ("client_id", "client_secret"):
    with open(os.path.join(home, f"{name}.txt"), "w", encoding="utf-8") as f:
        f.write(client[name] + "\n")
os.umask(old)
print(f"Saved client {client['client_id'].split('-')[0]}-… to ~/client_id.txt and ~/client_secret.txt")
EOF
elif [ ! -f "$HOME/client_id.txt" ] || [ ! -f "$HOME/client_secret.txt" ]; then
    echo "Error: no OAuth client found."
    echo "Download the client JSON from Google Auth Platform > Clients and re-run,"
    echo "or pass its path: ./bootstrap.sh path/to/client_secret.json"
    echo "On ChromeOS, share Downloads with Linux (Files app: right-click Downloads >"
    echo "Share with Linux) or move the file into Linux files."
    exit 1
else
    echo "Using the OAuth client already saved in ~/client_id.txt"
fi

# --- 3. Register with Antigravity -------------------------------------------
"$SCRIPT_DIR/agy_mcp_setup.sh" || exit 1

# --- 4. List configured servers ---------------------------------------------
if command -v agy > /dev/null 2>&1; then
    echo ""
    PATTERN="^($(echo "$SERVERS" | tr ' ' '|'))[[:space:]]"
    agy mcp list 2>&1 | grep -E "^NAME|$PATTERN" || true
fi
