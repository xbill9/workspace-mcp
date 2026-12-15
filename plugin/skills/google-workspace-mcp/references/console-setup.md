# Google Cloud console setup

These steps have no public API, so they are done in the Cloud console. Each is
one-time per Google Cloud project. Replace `PROJECT` with your project ID.

## Contents

1. Enable the APIs (when gcloud auth is not available)
2. OAuth consent screen and scopes
3. OAuth client
4. Client secret file
5. Chat app

## 1. Enable the APIs

`bootstrap.sh` and `init.sh` do this with `gcloud`. When `gcloud` cannot
authenticate, one console page enables all 17 services in one go:

```
https://console.cloud.google.com/flows/enableapi?apiid=gmail.googleapis.com,drive.googleapis.com,docs.googleapis.com,sheets.googleapis.com,slides.googleapis.com,calendar-json.googleapis.com,chat.googleapis.com,people.googleapis.com,tasks.googleapis.com,gmailmcp.googleapis.com,drivemcp.googleapis.com,docsmcp.googleapis.com,sheetsmcp.googleapis.com,slidesmcp.googleapis.com,calendarmcp.googleapis.com,chatmcp.googleapis.com,tasksmcp.googleapis.com&project=PROJECT
```

Click **Next**, then **Enable**. People has no separate MCP service.

## 2. OAuth consent screen and scopes

`https://console.cloud.google.com/auth/overview?project=PROJECT`

- If it says "not configured yet": **Get Started**, app name
  `Workspace MCP Servers`, support email, Audience **Internal** (External only
  if Internal is unavailable, then add yourself as a test user), contact email,
  agree, **Create**.
- **Data Access → Add or remove scopes → Manually add scopes**: paste the
  comma-separated scopes from `servers.md`, **Add to table**, **Update**, then
  **Save** at the bottom of the page.

Check the result on the Data Access page. The sensitive-scopes table is paged
(10 rows per page), so count rows on every page before concluding one is
missing. The Save button is greyed out once nothing is pending.

## 3. OAuth client

`https://console.cloud.google.com/auth/clients/create?project=PROJECT`

- Application type **Web application**, name e.g. `agy-workspace-mcp`.
- Authorized redirect URIs:
  - `https://antigravity.google/oauth-callback` (Antigravity CLI & IDE)
  - `http://localhost:8765/callback` (only if you also use Claude Code)
  - `https://claude.ai/api/mcp/auth_callback` (only for claude.ai / Claude Desktop connectors)

  Note: every MCP client sharing one OAuth client shares one Google grant
  (revoking a token in one client signs out the others). Prefer a dedicated
  OAuth client for Antigravity if you also use Claude Code or Codex; see
  `clients.md`.
- Tick **Use this client for an AI-powered agent**. Required since general
  availability on 2026-11-24: without it the servers return a generic invalid
  token error. It cannot be turned off later, so use a client that serves only
  the agent (`general-availability.md`).
- **Create**.

## 4. Client secret file

The secret is shown only when a client or secret is created. On the client's
page, click **Add secret**, then the download button on the new secret. It
saves `client_secret_<n>_<client-id>.json` (or `client_secret_<client-id>.json`)
to your browser's download folder.

`./bootstrap.sh` picks up the newest `client_secret_*.json` in `~/Downloads`
(and ChromeOS's shared Downloads) and saves `~/client_id.txt` and
`~/client_secret.txt` (mode 600) without printing the secret. Alternatively,
run `source ./save_oauth.sh` to enter them interactively.

Afterwards the downloaded JSON can be deleted.

## 5. Chat app

Required by the Chat MCP server.
`https://console.cloud.google.com/apis/api/chat.googleapis.com/hangouts-chat?project=PROJECT`

- App name `Chat MCP`
- Avatar URL `https://developers.google.com/chat/images/quickstart-app-avatar.png`
- Description `Chat MCP server`
- Interactive features: **off**
- Logs: **Log errors to Logging** ticked
- **Save**

Leave "Build this Chat app as a Workspace add-on" as it is. Clearing it cannot
be undone and Google's guide does not mention it.
