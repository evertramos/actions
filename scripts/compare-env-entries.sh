#!/bin/bash

# Compare entries in a .env-secrets file with GitHub environment secrets/variables
# Requirements: GitHub CLI (gh) authenticated; read access to the target repo

set -euo pipefail

# Defaults
ENV_FILE=".env-secrets"
REPO=""
ENV_NAME=""

usage() {
    echo "Usage: $0 -e ENV_NAME [-r REPO_OWNER/REPO_NAME] [-f PATH_TO_ENV_SECRETS]" >&2
    echo "  -e ENV_NAME   GitHub environment to check (required)" >&2
    echo "  -r REPO       Repository (optional; defaults to current repo)" >&2
    echo "  -f FILE       Path to .env-secrets (optional; default: .env-secrets)" >&2
    exit 1
}

while getopts "e:r:f:h" opt; do
    case $opt in
        e) ENV_NAME="$OPTARG" ;;
        r) REPO="$OPTARG" ;;
        f) ENV_FILE="$OPTARG" ;;
        h) usage ;;
        *) usage ;;
    esac
done

if [[ -z "$ENV_NAME" ]]; then
    echo "❌ Missing required -e ENV_NAME" >&2
    usage
fi

if [[ ! -f "$ENV_FILE" ]]; then
    echo "❌ Env file not found: $ENV_FILE" >&2
    exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
    echo "❌ GitHub CLI (gh) is not installed" >&2
    exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
    echo "❌ Not authenticated with gh; run: gh auth login" >&2
    exit 1
fi

# Build gh command
GH_CMD=(gh)
if [[ -n "$REPO" ]]; then
    GH_CMD+=("-R" "$REPO")
fi

echo "ℹ️  Checking env file: $ENV_FILE"
echo "ℹ️  Target repo: ${REPO:-current}"
echo "ℹ️  Target environment: $ENV_NAME"

# Load desired keys from file (ignore comments/empty lines; strip values after '=')
mapfile -t DESIRED < <(sed 's/#.*//' "$ENV_FILE" | sed 's/[[:space:]]//g' | sed 's/=.*//' | sed '/^$/d')

if [[ ${#DESIRED[@]} -eq 0 ]]; then
    echo "⚠️  No entries found in $ENV_FILE" >&2
    exit 1
fi

# Fetch existing secrets and variables
mapfile -t EXISTING_SECRETS < <("${GH_CMD[@]}" secret list --env "$ENV_NAME" --json name -q '.[].name' 2>/dev/null || true)
mapfile -t EXISTING_VARS    < <("${GH_CMD[@]}" variable list --env "$ENV_NAME" --json name -q '.[].name' 2>/dev/null || true)

# Build lookup via associative arrays
declare -A LOOKUP
for s in "${EXISTING_SECRETS[@]}"; do LOOKUP[$s]=1; done
for v in "${EXISTING_VARS[@]}";    do LOOKUP[$v]=1; done

missing=()
for key in "${DESIRED[@]}"; do
    if [[ -z "${LOOKUP[$key]:-}" ]]; then
        missing+=("$key")
    fi
done

# Report
if [[ ${#missing[@]} -eq 0 ]]; then
    echo "✅ All ${#DESIRED[@]} entries from $ENV_FILE exist as secrets or variables in '$ENV_NAME'."
    exit 0
else
    echo "❌ Missing entries (${#missing[@]}):"
    for m in "${missing[@]}"; do
        echo "  - $m"
    done
    exit 1
fi
