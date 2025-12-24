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

# Build lookups
declare -A LOOKUP_TARGET
for s in "${EXISTING_SECRETS[@]}"; do LOOKUP_TARGET[$s]=1; done
for v in "${EXISTING_VARS[@]}";    do LOOKUP_TARGET[$v]=1; done

declare -A LOOKUP_FILE
for k in "${DESIRED[@]}"; do LOOKUP_FILE[$k]=1; done

# Missing in target (present in file, absent in secrets/vars)
missing=()
for key in "${DESIRED[@]}"; do
    if [[ -z "${LOOKUP_TARGET[$key]:-}" ]]; then
        missing+=("$key")
    fi
done

# Extra in target (present in secrets/vars, absent in file)
extra=()
for key in "${EXISTING_SECRETS[@]}" "${EXISTING_VARS[@]}"; do
    if [[ -z "${LOOKUP_FILE[$key]:-}" ]]; then
        extra+=("$key")
    fi
done

# Report
status=0
if [[ ${#missing[@]} -eq 0 ]]; then
    echo "✅ No missing entries (file -> target)"
else
    echo "❌ Missing in target (${#missing[@]}):"
    for m in "${missing[@]}"; do
        echo "  - $m"
    done
    status=1
fi

if [[ ${#extra[@]} -eq 0 ]]; then
    echo "✅ No extra entries (target -> file)"
else
    echo "❌ Extra in target (${#extra[@]}):"
    for e in "${extra[@]}"; do
        echo "  - $e"
    done
    status=1
fi

echo "" 
echo "Summary:"
echo "  From file (.env-secrets): ${#DESIRED[@]} entries"
echo "  In target (secrets+variables): $(( ${#EXISTING_SECRETS[@]} + ${#EXISTING_VARS[@]} )) entries"
echo "  Missing: ${#missing[@]} | Extra: ${#extra[@]}"

exit $status
