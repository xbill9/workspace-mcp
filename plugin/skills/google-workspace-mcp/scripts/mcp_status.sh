#!/bin/bash

# Sign-in status of the Google Workspace MCP servers in Antigravity (agy).
#
#   mcp_status.sh [--verify]
#
# For each server: whether it is registered in ~/.gemini/config/mcp_config.json
# (via `agy mcp list`), whether Antigravity holds a token in
# ~/.gemini/antigravity-cli/mcp_oauth_tokens.json, minutes until that token
# expires, and whether a refresh token exists. Prints names, expiry times and
# valid/invalid only; token values are never printed.
#
# --verify also asks Google (oauth2.googleapis.com/tokeninfo) whether each
# token is still accepted. A token can be revoked before it expires (for
# example when another MCP client sharing the same OAuth client revokes a
# token); expiry time alone does not show that. Each token goes only to Google,
# the service that issued it.

LIST=$(agy mcp list 2>&1 || true)
VERIFY=0
[ "${1:-}" = "--verify" ] && VERIFY=1

python3 - "$LIST" "$VERIFY" <<'EOF'
import datetime, json, os, re, stat, sys, urllib.error, urllib.parse, urllib.request

verify = sys.argv[2] == "1"

SERVERS = [
    ("gmail",    "https://gmailmcp.googleapis.com/mcp/v1"),
    ("drive",    "https://drivemcp.googleapis.com/mcp/v1"),
    ("docs",     "https://docsmcp.googleapis.com/mcp/v1"),
    ("sheets",   "https://sheetsmcp.googleapis.com/mcp/v1"),
    ("slides",   "https://slidesmcp.googleapis.com/mcp/v1"),
    ("calendar", "https://calendarmcp.googleapis.com/mcp/v1"),
    ("chat",     "https://chatmcp.googleapis.com/mcp/v1"),
    ("people",   "https://people.googleapis.com/mcp/v1"),
    ("tasks",    "https://tasksmcp.googleapis.com/mcp/v1"),
]

listed = {}
for line in sys.argv[1].splitlines():
    parts = line.split()
    if len(parts) >= 4 and parts[0] != "NAME":
        listed[parts[0]] = parts[2]  # enabled / disabled

token_path = os.path.expanduser("~/.gemini/antigravity-cli/mcp_oauth_tokens.json")
config_path = os.path.expanduser("~/.gemini/config/mcp_config.json")

try:
    with open(token_path, encoding="utf-8") as fh:
        store = json.load(fh)
except (OSError, ValueError):
    store = {}

def parse_expiry(raw):
    if not raw:
        return None
    if isinstance(raw, (int, float)):
        return raw / 1000 if raw > 1e11 else float(raw)
    if isinstance(raw, str):
        # Go RFC3339Nano timestamps may have 9 fractional digits; Python <3.11
        # handles up to 6. Normalize fractional seconds and trailing Z.
        s = raw.strip()
        if s.endswith("Z"):
            s = s[:-1] + "+00:00"
        s = re.sub(r"(\.\d{6})\d+", r"\1", s)
        try:
            return datetime.datetime.fromisoformat(s).timestamp()
        except ValueError:
            return None
    return None

def accepted(token):
    data = urllib.parse.urlencode({"access_token": token}).encode()
    try:
        urllib.request.urlopen("https://oauth2.googleapis.com/tokeninfo", data=data, timeout=15)
        return True
    except urllib.error.HTTPError:
        return False

now = datetime.datetime.now(datetime.timezone.utc).timestamp()

print(f"{'server':<9} {'registered':<11} {'token':<8} {'min left':>8}  refresh")
signed_in = 0
revoked = 0
for name, url in SERVERS:
    reg = listed.get(name, "no")
    entry = store.get(url) if isinstance(store, dict) else None
    tok_obj = entry.get("token") if isinstance(entry, dict) else None
    access = tok_obj.get("access_token") if isinstance(tok_obj, dict) else None
    if access:
        exp = parse_expiry(tok_obj.get("expiry"))
        left = (exp - now) / 60 if exp is not None else None
        refresh = bool(tok_obj.get("refresh_token"))
        live = left is None or left > 0
        tok = "valid" if live else "expired"
        if live and verify and not accepted(access):
            live, tok = False, "revoked"
            revoked += 1
        signed_in += int(live)
        mins = "-" if left is None else f"{left:.0f}"
        ref = "yes" if refresh else "no"
    else:
        tok, mins, ref = "none", "-", "-"
    print(f"{name:<9} {reg:<11} {tok:<8} {mins:>8}  {ref}")

label = "a token Google accepts" if verify else "an unexpired token"
print(f"\n{signed_in} of {len(SERVERS)} servers hold {label}.")
if revoked:
    print(f"{revoked} token(s) were revoked before expiry; re-authenticate them in /mcp.")
if not verify:
    print("Expiry alone does not show revocation; add --verify to ask Google.")

for label_name, p in (("mcp_config.json", config_path), ("mcp_oauth_tokens.json", token_path)):
    try:
        mode = stat.S_IMODE(os.stat(p).st_mode)
        if mode & 0o077:
            print(f"Warning: {p} is mode {oct(mode)[2:]}; run `chmod 600 {p}`.")
    except OSError:
        pass
EOF
