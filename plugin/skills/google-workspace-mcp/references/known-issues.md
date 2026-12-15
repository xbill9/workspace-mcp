# Known issues: sign-in and tokens

Key OAuth behaviors observed with Antigravity CLI (`agy`) and the Google
Workspace MCP servers.

## 1. Refresh tokens work natively in Antigravity

Unlike Claude Code (without custom metadata) and Codex CLI, Antigravity CLI
sends `access_type=offline&prompt=consent` in its authorization request and
stores a `refresh_token` alongside the `access_token` in
`~/.gemini/antigravity-cli/mcp_oauth_tokens.json`. When an access token
expires, Antigravity exchanges the refresh token for a new access token without
opening a browser.

## 2. Shared OAuth client revocation

To Google, one OAuth client is one app with one grant per user. If you share
the same OAuth client across multiple MCP clients (e.g., Antigravity CLI,
Claude Code, Codex CLI):

- Revoking a token in any client revokes the entire grant for that OAuth client
  at Google — including Antigravity's access tokens and refresh tokens.
- Claude Code revokes its old token whenever you re-sign in a working server,
  which signs Antigravity out too.
- **Antigravity trusts stored expiry times.** If Google rejects an access token
  that was revoked while its stored expiry is still in the future, Antigravity
  fails with `tools/list: Unauthorized` and does not automatically refresh it.

How to check and avoid this:

- Run `./mcp_status.sh --verify` to ask Google (`oauth2.googleapis.com/tokeninfo`)
  whether each stored token is still accepted. Revoked tokens are reported as
  `revoked` even when `min left` is positive.
- Prefer a dedicated Web application OAuth client for Antigravity (same GCP
  project, same consent screen) so sign-ins or revocations in other MCP clients
  never affect Antigravity.

## 3. Broad scope requests

Antigravity requests every scope listed in each server's OAuth
protected-resource metadata (`scopes_supported`). For Gmail, that includes
`https://mail.google.com/` ("Read, compose, send, and permanently delete all
your email from Gmail").

- All 56 advertised scopes across the 9 servers are listed in `servers.md` so
  they can be added to the OAuth consent screen.
- Using a dedicated OAuth client for Antigravity keeps that broader grant
  separate from other MCP clients that pin narrower scopes.

## 4. Credential file permissions

Antigravity stores:

- OAuth `clientId` and `clientSecret` in `~/.gemini/config/mcp_config.json`
- Access tokens, refresh tokens, and `client_secret` in
  `~/.gemini/antigravity-cli/mcp_oauth_tokens.json` (created mode `644` by
  default on Linux)

On multi-user Linux systems with a mode-755 home directory, other local users
could read mode-644 files. `agy_mcp_setup.sh` sets `mcp_config.json` to mode
`600`, and `mcp_status.sh` warns if either file is readable by group or others.
Lock down the token file after authenticating:

```bash
chmod 600 ~/.gemini/antigravity-cli/mcp_oauth_tokens.json
```
