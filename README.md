# Workspace MCP

This workspace provides scripts and an Antigravity (`agy`) plugin to initialize a Google Cloud project and connect **Antigravity CLI / IDE** (as well as Gemini CLI, Claude Code, and Codex CLI) to the Google Workspace remote Model Context Protocol (MCP) servers.

Google Workspace MCP is generally available since 2026-11-24 for Gmail, Drive, Docs, Sheets, Slides, Calendar, Chat, and Tasks; People stays in preview. GA requires the OAuth client to be marked **Use this client for an AI-powered agent**, and brings form elicitation (confirmation prompts) and usage tiers. Details: [`general-availability.md`](plugin/skills/google-workspace-mcp/references/general-availability.md).

## Install as an Antigravity plugin

The setup is packaged as the `google-workspace-mcp` skill inside `plugin/`, so Antigravity can walk through setup, check what is already done, verify tokens, and test:

```bash
make install
# or directly:
agy plugin install ./plugin
```

The skill lives in `plugin/skills/google-workspace-mcp/`: `SKILL.md`, the scripts in `scripts/`, and `references/` for the console steps, scopes, tools, and known issues. The scripts at the repo root (`agy_mcp_setup.sh`, `bootstrap.sh`, `mcp_probe.sh`, `mcp_status.sh`, `mcp_test.sh`) are wrappers around the skill's copies, so everything works from a direct clone too.

## Antigravity OAuth & known issues

Key behaviors to know when using Antigravity (`agy`) with Workspace MCP (full details in [`known-issues.md`](plugin/skills/google-workspace-mcp/references/known-issues.md) and [`quirks.md`](plugin/skills/google-workspace-mcp/references/quirks.md)):

- 🟢 **Sign-ins renew automatically.** Antigravity sends `access_type=offline&prompt=consent` and stores refresh tokens in `~/.gemini/antigravity-cli/mcp_oauth_tokens.json`, so sign-ins renew without a browser.
- ⚠️ **Shared OAuth clients share one Google grant.** If you share the same OAuth client with Claude Code or Codex CLI, revoking or re-authenticating a working token in another client revokes Antigravity's tokens too. Antigravity trusts stored expiry times and will fail with `Unauthorized` rather than refreshing a revoked token. Use `./mcp_status.sh --verify` to detect revoked tokens, or create a dedicated OAuth client for Antigravity ([`clients.md`](plugin/skills/google-workspace-mcp/references/clients.md)).
- ⚠️ **Broad scope requests.** Antigravity requests every scope advertised by each server (including `https://mail.google.com/` for Gmail), so all 56 scopes below must be allowed on the OAuth consent screen.
- 🔒 **Lock down credential file permissions.** `agy_mcp_setup.sh` sets `~/.gemini/config/mcp_config.json` to mode `600`. After signing in, also run `chmod 600 ~/.gemini/antigravity-cli/mcp_oauth_tokens.json` (`mcp_status.sh` warns if either file is group/world readable).

## Servers

| Server | URL | Tools |
|---|---|---|
| gmail | `https://gmailmcp.googleapis.com/mcp/v1` | 30 |
| drive | `https://drivemcp.googleapis.com/mcp/v1` | 15 |
| docs | `https://docsmcp.googleapis.com/mcp/v1` | 2 |
| sheets | `https://sheetsmcp.googleapis.com/mcp/v1` | 9 |
| slides | `https://slidesmcp.googleapis.com/mcp/v1` | 4 |
| calendar | `https://calendarmcp.googleapis.com/mcp/v1` | 9 |
| chat | `https://chatmcp.googleapis.com/mcp/v1` | 9 |
| people | `https://people.googleapis.com/mcp/v1` | 3 |
| tasks | `https://tasksmcp.googleapis.com/mcp/v1` | 9 |
| workspace-developer | `https://workspace-developer.goog/mcp` | docs search, no OAuth |

Tool counts are from the servers' `tools/list` on 2026-11-29 (90 tools across the 9 OAuth servers). All servers use Streamable HTTP and OAuth 2.0 (except `workspace-developer`, which is public).

### MCP protocol version

`./mcp_probe.sh` checks each server without credentials:

- `gmail`, `drive`, `docs`, `sheets`, `slides`, `calendar`, `chat`, and `tasks` (8 of 9 servers) advertise the stateless `2026-07-28` spec via `server/discover` alongside `2024-11-05` through `2025-11-25`.
- `people` does not answer `server/discover` and uses the `2025-11-25` handshake.
- All nine negotiate `2025-11-25` over `initialize`.

## Quick start: `bootstrap.sh`

Once the one-time Cloud console steps (2–4 below) are done, one command does the rest:

```bash
./bootstrap.sh                          # newest ~/Downloads/client_secret_*.json
./bootstrap.sh path/to/client.json      # or a specific client file
```

It enables all 9 Workspace APIs and 8 MCP services (`--no-apis` skips this), extracts the OAuth client ID and secret from the downloaded JSON into `~/client_id.txt` and `~/client_secret.txt` (mode 600, never printed), registers all 9 Workspace servers + `workspace-developer` in `~/.gemini/config/mcp_config.json`, and prints `agy mcp list`.

## Scripts

### `init.sh`
Initializes the Google Cloud environment.
- Sets the project ID.
- Enables the Gmail, Drive, Docs, Sheets, Slides, Calendar, Chat, People, and Tasks APIs.
- Enables the matching MCP services (`gmailmcp`, `drivemcp`, `docsmcp`, `sheetsmcp`, `slidesmcp`, `calendarmcp`, `chatmcp`, `tasksmcp`; People serves MCP from `people.googleapis.com`).
- Creates a `.env` file with default configurations.
- Configures Application Default Credentials (ADC).
- Runs `./agy_mcp_setup.sh` automatically if `~/client_id.txt` and `~/client_secret.txt` exist.

### `agy_mcp_setup.sh`
Registers the 9 Workspace MCP servers plus `workspace-developer` (or a named subset, e.g. `./agy_mcp_setup.sh tasks`) in Antigravity (`~/.gemini/config/mcp_config.json`, mode 600), using the OAuth client saved by `save_oauth.sh` or `bootstrap.sh`.

### `mcp_setup.sh`
Runs `./agy_mcp_setup.sh`, lists configured servers with `agy mcp list`, and prints authentication and verification steps.

### `mcp_probe.sh`
Reports, without credentials, each server's advertised MCP versions, negotiated legacy version, tool list, and OAuth resource scopes.

### `mcp_status.sh`
Shows, per server, whether it is registered in `agy mcp list`, whether Antigravity holds a token in `~/.gemini/antigravity-cli/mcp_oauth_tokens.json`, minutes until expiry, and refresh token status. `--verify` also asks Google (`oauth2.googleapis.com/tokeninfo`) whether each token is still accepted and reports revoked ones. Token values are never printed.

### `mcp_test.sh`
Read-only end-to-end test. Calls one read-only tool per server over Streamable HTTP using Antigravity's stored OAuth tokens and grades each server from the tool results (`./mcp_test.sh tasks` tests one server). Exit status is 0 only when every requested server passes.

### `save_oauth.sh`
Prompts for (or reloads) Project ID, Client ID, and Client Secret (masked, saved mode 600) in your home directory, and exports `PROJECT_ID`, `CLIENT_ID`, and `CLIENT_SECRET`. Source it: `source ./save_oauth.sh`.

### `set_env.sh` & `set_adc.sh`
`set_env.sh` refreshes `.env` from the active `gcloud` project. `source ./set_adc.sh` ensures `gcloud` and ADC are authenticated.

### `claude_mcp_setup.sh` & `codex_mcp_setup.sh`
Helper scripts to register the same 9 Workspace servers + `workspace-developer` in Claude Code or Codex CLI. (For the full Claude Code plugin with pinned scopes and refresh-token metadata, see [workspace-mcp-claude](https://github.com/xbill9/workspace-mcp-claude).)

## Getting Started with Antigravity (`agy`)

1. Run `./init.sh` and follow the prompts to set your Project ID.
2. Configure the Chat app (required by the Chat server): Google Cloud console → **Google Chat API → Manage → Configuration**. App name `Chat MCP`, avatar `https://developers.google.com/chat/images/quickstart-app-avatar.png`, description `Chat MCP server`, interactive features off, **Log errors to Logging**, Save.
3. Configure the OAuth consent screen: **Google Auth Platform → Branding → Get Started**, Audience **Internal** (or External plus yourself as a test user), then add the 56 scopes below under **Data Access**.
4. Create the OAuth client: **Google Auth Platform → Clients → Create Client**, type **Web application**, tick **Use this client for an AI-powered agent** (required since GA 2026-11-24), and add Authorized redirect URI:
   - `https://antigravity.google/oauth-callback` (Antigravity CLI & IDE)
5. Download the client JSON and run `./bootstrap.sh --no-apis`, or run `source ./save_oauth.sh` followed by `./agy_mcp_setup.sh`.
6. Authenticate each server in Antigravity:
   - **Antigravity CLI (`agy`):** start `agy`, run `/mcp`, select each server, choose **Authenticate**, and paste the authorization code shown on `https://antigravity.google/oauth-callback`.
   - **Antigravity IDE/GUI:** **Settings > Customizations > Installed MCP Servers → Refresh → Authenticate**.
7. Lock down token permissions: `chmod 600 ~/.gemini/antigravity-cli/mcp_oauth_tokens.json`.
8. Verify with `./mcp_status.sh --verify` and `./mcp_test.sh`.

### OAuth scopes

| Server | Scopes (`https://www.googleapis.com/auth/…`, except `https://mail.google.com/`) |
|---|---|
| gmail | `gmail.readonly`, `gmail.compose`, `gmail.modify`, `gmail.settings.basic`, `https://mail.google.com/`, `gmail.drafts`, `gmail.drafts.create`, `gmail.drafts.readonly`, `gmail.labels`, `gmail.labels.create`, `gmail.labels.readonly`, `gmail.messages`, `gmail.messages.delete`, `gmail.messages.modify`, `gmail.messages.readonly`, `gmail.metadata`, `gmail.send`, `gmail.send.self`, `gmail.settings.filters`, `gmail.settings.filters.readonly` |
| drive | `drive.readonly`, `drive.file`, `drive` |
| docs | `drive.readonly`, `drive.file`, `documents.readonly`, `documents`, `drive` |
| sheets | `drive.readonly`, `drive.file`, `spreadsheets.readonly`, `spreadsheets`, `drive` |
| slides | `drive.readonly`, `drive.file`, `presentations.readonly`, `presentations`, `drive` |
| calendar | `calendar.calendarlist.readonly`, `calendar.events.freebusy`, `calendar.events.readonly`, `calendar.events`, `calendar`, `calendar.acls`, `calendar.calendarlist`, `calendar.calendars`, `calendar.calendars.readonly`, `calendar.freebusy`, `calendar.readonly`, `calendar.settings.readonly` |
| chat | `chat.spaces.readonly`, `chat.memberships.readonly`, `chat.messages.readonly`, `chat.messages.create`, `chat.users.readstate`, `chat.users.spacesettings`, `chat.spaces`, `chat.memberships`, `chat.messages`, `chat.users.readstate.readonly` |
| people | `directory.readonly`, `userinfo.profile`, `contacts.readonly` |
| tasks | `tasks.readonly`, `tasks` |

## Getting Started with Gemini CLI

1. Complete steps 1–4 above (adding Gemini CLI's redirect URI if needed).
2. Run `source ./save_oauth.sh` so `${CLIENT_ID}` and `${CLIENT_SECRET}` in `.gemini/settings.json` resolve.
3. Start Gemini CLI and authenticate each server via `/mcp auth <server>`.

## Security

These servers can read, change, and delete Workspace data as you. Content in emails, documents, and chat messages can carry hidden instructions (indirect prompt injection), so treat returned content as untrusted data and confirm before sending, deleting, trashing, or sharing anything.

## References

- [Configure the Google Workspace MCP servers](https://developers.google.com/workspace/guides/configure-mcp-servers)
- [MCP Configuration for Google Workspace with Antigravity CLI](https://dev.to/gde/mcp-configuration-for-google-workspace-with-antigravity-cli-3f34)
- [The 2026-07-28 MCP specification](https://blog.modelcontextprotocol.io/posts/2026-07-28/)
- [Google Cloud MCP known issues](https://docs.cloud.google.com/mcp/known-issues)
- [Google Workspace MCP Codelab](https://codelabs.developers.google.com/google-workspace-mcp-gemini-cli#0)
