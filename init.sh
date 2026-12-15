#!/bin/bash

# Check if gcloud is authenticated
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q "@"; then
    echo "Error: No active gcloud account found."
    echo "Please run 'gcloud auth login' and try again."
    exit 1
fi

if [ -f "$HOME/project_id.txt" ]; then
    PROJECT_ID=$(cat "$HOME/project_id.txt")
else
    read -r -p "Enter Project ID: " PROJECT_ID
    echo "$PROJECT_ID" > "$HOME/project_id.txt"
fi

gcloud config set project "$PROJECT_ID"

echo "Using Project ID $PROJECT_ID"

# Enable Workspace APIs
gcloud services enable \
    gmail.googleapis.com \
    drive.googleapis.com \
    docs.googleapis.com \
    sheets.googleapis.com \
    slides.googleapis.com \
    calendar-json.googleapis.com \
    chat.googleapis.com \
    people.googleapis.com \
    tasks.googleapis.com \
    --project="$PROJECT_ID"

# Enable Workspace MCP services (People serves MCP from people.googleapis.com)
gcloud services enable \
    gmailmcp.googleapis.com \
    drivemcp.googleapis.com \
    docsmcp.googleapis.com \
    sheetsmcp.googleapis.com \
    slidesmcp.googleapis.com \
    calendarmcp.googleapis.com \
    chatmcp.googleapis.com \
    tasksmcp.googleapis.com \
    --project="$PROJECT_ID"

cat <<EOF > .env
GOOGLE_GENAI_USE_VERTEXAI=True
GOOGLE_CLOUD_PROJECT=$PROJECT_ID
GOOGLE_CLOUD_LOCATION=us-central1
GENAI_MODEL="gemini-2.5-flash"
EOF

# shellcheck disable=SC1091
source .env

if [ -z "$CLOUD_SHELL" ]; then
    if ! gcloud auth application-default print-access-token > /dev/null 2>&1; then
        echo "ADC expired or not found. Initializing login..."
        gcloud auth application-default login
    else
        echo "ADC is valid."
    fi
fi

# Automatically configure Antigravity (agy) MCP servers if OAuth credentials exist
if [ -f "$HOME/client_id.txt" ] && [ -f "$HOME/client_secret.txt" ]; then
    echo ""
    echo "Configuring Antigravity (agy) MCP servers..."
    ./agy_mcp_setup.sh
fi

echo "Environment setup"
cat .env

echo "Cloud Login"
gcloud auth list
