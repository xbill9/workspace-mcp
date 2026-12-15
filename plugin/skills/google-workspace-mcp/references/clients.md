# Using the servers from more than one MCP client

The same nine Workspace MCP servers (plus `workspace-developer`) can be used
from Antigravity CLI, Claude Code, Codex CLI, and Gemini CLI. Each client signs
in differently, and the differences decide what has to be set up on the OAuth
client, how broad the grant is, where the tokens end up, and how long a sign-in
lasts.

## How each client signs in

| | Antigravity CLI (`agy`) | Claude Code | Codex CLI | Gemini CLI |
|---|---|---|---|---|
| Config | `~/.gemini/config/mcp_config.json`, `"oauth": {"clientId", "clientSecret"}` | `claude mcp add-json` | `~/.codex/config.toml`, `[mcp_servers.<name>.oauth]` | `.gemini/settings.json` in this repo |
| Client secret in config | yes (`mcp_config.json`, keep mode 600) | no (credential store) | yes (`config.toml`) | no (`${CLIENT_SECRET}` from env) |
| Redirect URI | `https://antigravity.google/oauth-callback`, fixed | `http://localhost:8765/callback` | `callback_url` (`http://127.0.0.1/callback`) | local callback |
| Scopes requested | every scope the server lists (56 total across 9 servers) | pinned per server | `--scopes` on `codex mcp login` | pinned per server in `settings.json` |
| `access_type=offline` | yes, with `prompt=consent` | only via custom `authServerMetadataUrl` | no | varies |
| Refresh token stored | yes | with `authServerMetadataUrl` | no | varies |
| Tokens stored in | `~/.gemini/antigravity-cli/mcp_oauth_tokens.json` (mode 644 by default; `chmod 600` recommended) | Claude Code credential store | desktop keyring or `$CODEX_HOME/.credentials.json` | Gemini CLI token store |
| Sign-in lasts | renews without a browser | renews with metadata URL, else 1 hour | 1 hour | varies |
| Finishing the sign-in | paste the code shown on `antigravity.google/oauth-callback` | browser returns to local listener | browser or `--no-browser` | `/mcp auth <name>` |

## What one shared OAuth client means

All clients can use one Web application client, provided it lists every
redirect URI:

- `https://antigravity.google/oauth-callback` (Antigravity CLI & IDE)
- `http://localhost:8765/callback` (Claude Code; Codex if `callback_url` matches)
- `https://claude.ai/api/mcp/auth_callback` (claude.ai / Claude Desktop connectors)

However, to Google, one OAuth client is one app with one grant per user:

- Revoking a token in one client (for example, re-signing in a working server
  in Claude Code, or revoking a Codex token) invalidates Antigravity's access
  and refresh tokens too.
- Grants are cumulative: once Antigravity signs in with all advertised scopes,
  the shared OAuth client holds full Gmail access (`https://mail.google.com/`).

## Recommendation: one OAuth client per MCP client

Create a separate Web application OAuth client for Antigravity (same GCP
project, same consent screen, **Use this client for an AI-powered agent**
ticked) to get:

- **Separate grants** — revocations or re-logins in other tools never sign
  Antigravity out.
- **Separate scope sets** — Antigravity's full-metadata scopes stay isolated.
- **One redirect URI per client** (`https://antigravity.google/oauth-callback`).
