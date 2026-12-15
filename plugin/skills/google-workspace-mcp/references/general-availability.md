# General availability (2026-11-24)

Google made the Workspace MCP servers generally available on 2026-11-24 for
Gmail, Drive, Docs, Sheets, Slides, Calendar, Chat and Tasks. People, Universal
Search and Classroom stay in preview. Source: Google's GA notice to the
Developer Preview Program and
[Configure the Google Workspace MCP servers](https://developers.google.com/workspace/guides/configure-mcp-servers)
(last updated 2026-11-24).

## Dates

| Date | What changes |
|---|---|
| 2026-11-24 | OAuth clients calling Workspace MCP must have **Use this client for an AI-powered agent** selected. New GA tools and servers (Tasks, Gmail `send_message`, Drive `trash_file`) require form elicitation on `/mcp/v1`. |
| 2027-02-01 | Form elicitation required for the tools that existed in preview (Gmail, Drive, Docs, Sheets, Slides, Calendar, Chat); clients without it get `MissingRequiredClientCapability`. Updated Workspace AI Tools Addendum takes effect; agents must use Workspace MCP (or the Workspace CLI) where it covers the API. |
| 2027-04-01 | Standard Tier limits enforced on all projects; Scaled Tier billing starts. |

## The four requirements, and where this setup stands

### 1. The OAuth client is marked as an AI-powered agent

Clients without the setting get a generic invalid token error (see Google's
guide known issues). The setting **cannot be turned off** once enabled, so a
client that also serves non-agent features needs a separate client for the
agent.

New setups tick **Use this client for an AI-powered agent** when creating the
OAuth client (`console-setup.md` §3). For Antigravity CLI, include
`https://antigravity.google/oauth-callback` in the client's Authorized redirect
URIs.

### 2. Agent traffic goes through MCP

Covered: Antigravity reaches Workspace through the MCP servers configured in
`~/.gemini/config/mcp_config.json`. Standard Tier is free, with 5,000 requests
per day per project per MCP service (per Google's GA notice).

### 3. Form elicitation

Workspace MCP asks for confirmation before high-impact actions (sending or
sharing, editing shared files, creating events, moving to trash) with a
`resultType: "input_required"` form, and blocks permanent deletion. The
read-only calls in `mcp_test.sh` are not among the gated actions.

### 4. Terms

Enabling the MCP services means accepting the Workspace AI Tools Addendum and
the Workspace APIs User Data and Developer Policy: no storing raw Workspace
data, no training or ads on it, and deleting cached or derived data within the
retention window and when access is revoked.

## Server and scope changes

| Change | Applied in |
|---|---|
| New server `tasks`, `https://tasksmcp.googleapis.com/mcp/v1`, API `tasks.googleapis.com`, service `tasksmcp.googleapis.com`, scopes `tasks.readonly`, `tasks`, 9 tools | `agy_mcp_setup.sh`, `bootstrap.sh`, `init.sh`, `mcp_probe.sh`, `mcp_status.sh`, `mcp_test.sh`, `.gemini/settings.json`, `claude_mcp_setup.sh`, `codex_mcp_setup.sh` |
| Public docs server `workspace-developer`, `https://workspace-developer.goog/mcp` (no OAuth) | `agy_mcp_setup.sh`, `claude_mcp_setup.sh`, `codex_mcp_setup.sh` |
| Gmail adds `gmail.modify` and `gmail.settings.basic` (`create_filter`) | `.gemini/settings.json`, `servers.md`, consent screen |
| Calendar adds `calendar.events` | `.gemini/settings.json`, `servers.md`, consent screen |
| Chat adds `chat.users.spacesettings` | `.gemini/settings.json`, `servers.md`, consent screen |
| All 56 advertised scopes documented across the 9 servers | `.gemini/settings.json`, `servers.md`, `README.md` |

## Refresh tokens

Antigravity CLI already requests `access_type=offline&prompt=consent` and
stores refresh tokens in `~/.gemini/antigravity-cli/mcp_oauth_tokens.json`, so
Antigravity sign-ins renew automatically without a browser.
