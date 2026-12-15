#!/bin/bash

# Read-only end-to-end test of the Google Workspace MCP servers in Antigravity (agy).
#
#   mcp_test.sh [server ...]      (default: all nine)
#
# Calls one read-only MCP tool per server directly over Streamable HTTP using
# the OAuth access tokens Antigravity stores in
# ~/.gemini/antigravity-cli/mcp_oauth_tokens.json. No data is modified.
# Exit status is 0 only if every requested server passes.

SERVERS="${*:-gmail drive docs sheets slides calendar chat people tasks}"

python3 - $SERVERS <<'EOF'
import json, os, sys, urllib.error, urllib.request

LEGACY = "2025-11-25"
URLS = {
    "gmail":    "https://gmailmcp.googleapis.com/mcp/v1",
    "drive":    "https://drivemcp.googleapis.com/mcp/v1",
    "docs":     "https://docsmcp.googleapis.com/mcp/v1",
    "sheets":   "https://sheetsmcp.googleapis.com/mcp/v1",
    "slides":   "https://slidesmcp.googleapis.com/mcp/v1",
    "calendar": "https://calendarmcp.googleapis.com/mcp/v1",
    "chat":     "https://chatmcp.googleapis.com/mcp/v1",
    "people":   "https://people.googleapis.com/mcp/v1",
    "tasks":    "https://tasksmcp.googleapis.com/mcp/v1",
}

token_path = os.path.expanduser("~/.gemini/antigravity-cli/mcp_oauth_tokens.json")
try:
    with open(token_path, encoding="utf-8") as fh:
        store = json.load(fh)
except (OSError, ValueError):
    store = {}

def get_token(server):
    entry = store.get(URLS[server]) if isinstance(store, dict) else None
    tok = entry.get("token") if isinstance(entry, dict) else None
    return tok.get("access_token") if isinstance(tok, dict) else None

def call_tool(server, tool_name, arguments=None):
    token = get_token(server)
    if not token:
        return None, "NO TOKEN"
    body = {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {"name": tool_name, "arguments": arguments or {}},
    }
    headers = {
        "Content-Type": "application/json",
        "Accept": "application/json, text/event-stream",
        "MCP-Protocol-Version": LEGACY,
        "Authorization": f"Bearer {token}",
    }
    req = urllib.request.Request(URLS[server], data=json.dumps(body).encode(), headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read().decode("utf-8", errors="replace").strip()
    except urllib.error.HTTPError as e:
        return None, f"HTTP {e.code}"
    except Exception as e:
        return None, str(e)

    # Handle either plain JSON or SSE ("data: {...}")
    payload = None
    if raw.startswith("{"):
        payload = json.loads(raw)
    else:
        for line in raw.splitlines():
            if line.startswith("data:"):
                chunk = line[5:].strip()
                if chunk.startswith("{"):
                    payload = json.loads(chunk)
                    break
    if not isinstance(payload, dict):
        return None, "BAD RESPONSE"
    if "error" in payload:
        return None, payload["error"].get("message", "RPC ERROR")
    result = payload.get("result") or {}
    if result.get("isError"):
        return None, "TOOL ERROR"
    return result, None

def find_drive_file(mime_type):
    res, err = call_tool("drive", "search_files", {
        "q": f"mimeType = '{mime_type}' and trashed = false",
        "pageSize": 1,
    })
    if err or not res:
        return None, err
    # Extract first file id from structuredContent or text content
    sc = res.get("structuredContent")
    if isinstance(sc, dict):
        files = sc.get("files") or []
        if files and isinstance(files[0], dict) and files[0].get("id"):
            return files[0]["id"], None
    for item in res.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "text":
            try:
                parsed = json.loads(item["text"])
                files = parsed.get("files") if isinstance(parsed, dict) else None
                if files and isinstance(files[0], dict) and files[0].get("id"):
                    return files[0]["id"], None
            except ValueError:
                pass
    return None, None

DIRECT_CALLS = {
    "gmail":    ("list_labels", {}),
    "drive":    ("list_recent_files", {"pageSize": 1}),
    "calendar": ("list_calendars", {}),
    "chat":     ("search_conversations", {}),
    "people":   ("get_user_profile", {}),
    "tasks":    ("list_task_lists", {}),
}

DRIVE_BACKED = {
    "docs":   ("application/vnd.google-apps.document",     "read_doc",          "documentId"),
    "sheets": ("application/vnd.google-apps.spreadsheet",  "get_spreadsheet",   "spreadsheetId"),
    "slides": ("application/vnd.google-apps.presentation", "read_presentation", "presentationId"),
}

servers = sys.argv[1:]
print(f"Testing: {' '.join(servers)}")
rows = []
for s in servers:
    if s not in URLS:
        rows.append((s, "UNKNOWN", 0, 1, "-"))
        continue
    if not get_token(s):
        rows.append((s, "NOT SIGNED IN", 0, 0, "-"))
        continue
    if s in DIRECT_CALLS:
        tool, args = DIRECT_CALLS[s]
        _, err = call_tool(s, tool, args)
        if err:
            rows.append((s, f"FAIL ({err[:10]})", 0, 1, tool))
        else:
            rows.append((s, "PASS", 1, 0, tool))
    elif s in DRIVE_BACKED:
        mime, tool, id_key = DRIVE_BACKED[s]
        file_id, derr = find_drive_file(mime)
        if derr:
            rows.append((s, f"SKIP (drive:{derr[:6]})", 0, 0, "-"))
        elif not file_id:
            rows.append((s, "NOT CALLED", 0, 0, "-"))
        else:
            _, err = call_tool(s, tool, {id_key: file_id})
            if err:
                rows.append((s, f"FAIL ({err[:10]})", 0, 1, tool))
            else:
                rows.append((s, "PASS", 1, 0, tool))

print(f"\n{'server':<9} {'result':<18} {'ok':>3} {'err':>4}  tools")
for s, status, ok, bad, tools in rows:
    print(f"{s:<9} {status:<18} {ok:>3} {bad:>4}  {tools}")

passed = sum(1 for r in rows if r[1] == "PASS")
print(f"\n{passed} of {len(rows)} servers passed.")
if passed < len(rows):
    print("NOT SIGNED IN means authenticate the server via /mcp in agy;")
    print("NOT CALLED usually means no matching Doc/Sheet/Slides file was found in Drive;")
    print("FAIL (HTTP 401) means the token expired or was revoked — check `./mcp_status.sh --verify`.")
sys.exit(0 if passed == len(rows) else 1)
EOF
