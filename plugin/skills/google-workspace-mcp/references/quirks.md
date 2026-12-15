# Quirks

Observed behavior while setting up and running the Google Workspace MCP servers
with Antigravity (`agy`). Sign-in and token limits with lasting impact are in
`known-issues.md`.

## 1. Antigravity (`agy`)

- **`agy mcp add` has no OAuth flags.** Without an `oauth` block in
  `~/.gemini/config/mcp_config.json`, `agy` refuses with `OAuth client ID
  required: server supports neither client ID metadata documents nor dynamic
  client registration`. Use `./agy_mcp_setup.sh` to write the `oauth` blocks.
- **Print mode (`agy -p`) does not start interactive sign-in.** Run `/mcp` in
  an interactive `agy` session (or use Antigravity IDE **Settings >
  Customizations > Installed MCP Servers**), select a server, and choose
  **Authenticate**.
- **Copy-paste callback.** Google redirects to
  `https://antigravity.google/oauth-callback`, which displays an authorization
  code to paste back into the CLI.
- **Revoked tokens look unexpired.** Antigravity trusts the stored expiry in
  `~/.gemini/antigravity-cli/mcp_oauth_tokens.json`; if a token was revoked
  before expiry, calls fail with `Unauthorized`. Use `./mcp_status.sh --verify`
  to check live acceptance with Google.
- **Token file defaults to mode 644.** Run
  `chmod 600 ~/.gemini/antigravity-cli/mcp_oauth_tokens.json` after signing in.

## 2. Google sign-in pages

- **People's sign-in has an extra step.** Before the permissions page it shows
  "Sign in to Workspace MCP Servers" with a **Continue** button.
- **The Allow button moves.** Chat's permissions often push **Allow** below the
  fold; scroll down if it is not visible.

## 3. Workspace MCP servers

- **Tool lists answer without a token.** All nine servers return `tools/list`
  unauthenticated (`./mcp_probe.sh`). Seeing a server listed or enabled in
  `agy mcp list` does not mean you are signed in; use `./mcp_status.sh --verify`
  and `./mcp_test.sh`.
- **Spec `2026-07-28` needs the `Mcp-Method` header.** `server/discover`
  without `Mcp-Method: server/discover` returns `-32602 Invalid params`. With
  it, 8 of 9 servers advertise `2026-07-28`; `people` returns
  `Method not supported`. All nine negotiate `2025-11-25` over `initialize`.
- **Docs' `update_doc` description is very long** (~35,410 characters).

## 4. Google Cloud console

- **One URL enables all 17 services** (`console-setup.md` §1).
- **People has no separate MCP service.** Enabling `people.googleapis.com`
  covers it.
- **The client secret is shown once.** Later visits show "Viewing and
  downloading client secrets is no longer available"; click **Add secret** to
  generate and download a new one.
- **Two one-way checkboxes:**
  - **Use this client for an AI-powered agent** on the OAuth client must be
    ticked since GA (2026-11-24) and cannot be turned off.
  - **Build this Chat app as a Workspace add-on** on the Chat app should be
    left as-is (clearing it cannot be undone).
- **Unused OAuth clients are deleted** after six months of inactivity.

## 5. Environment

- **gcloud cannot re-authenticate without a terminal.** Run `gcloud auth login`
  interactively if expired, or enable the APIs in the Cloud console.
- **ChromeOS keeps browser downloads outside Linux.** Share Downloads with
  Linux (appears under `/mnt/chromeos/MyFiles/Downloads`) or pass the JSON path
  to `./bootstrap.sh`.
