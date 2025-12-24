#!/bin/bash

# Script to clone GitHub Secrets and Variables from one environment to another
# This script uses GitHub CLI (gh) to copy all secrets and variables
# Make sure you have gh CLI installed and are authenticated

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}ℹ️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Function to display usage
usage() {
    echo "Usage: $0 -s SOURCE_ENV -t TARGET_ENV [-r REPO_OWNER/REPO_NAME] [--replace]"
    echo ""
    echo "Options:"
    echo "  -s SOURCE_ENV              Source environment name (e.g., production)"
    echo "  -t TARGET_ENV              Target environment name (e.g., development)"
    echo "  -r REPO_OWNER/REPO_NAME    Repository (optional, uses current repo if not specified)"
    echo "  --replace                  Overwrite existing secrets/variables in target environment"
    echo "  -h                         Display this help message"
    echo ""
    echo "Example:"
    echo "  $0 -s production -t development"
    exit 1
}

# Parse command line arguments
SOURCE_ENV=""
TARGET_ENV=""
REPO=""
REPLACE=false

# Parse long flag --replace before short options
args=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --replace)
            REPLACE=true
            shift
            ;;
        --)
            shift
            while [[ $# -gt 0 ]]; do args+=("$1"); shift; done
            break
            ;;
        *)
            args+=("$1")
            shift
            ;;
    esac
done
set -- "${args[@]}"

while getopts "s:t:r:h" opt; do
    case $opt in
        s) SOURCE_ENV="$OPTARG" ;;
        t) TARGET_ENV="$OPTARG" ;;
        r) REPO="$OPTARG" ;;
        h) usage ;;
        *) usage ;;
    esac
done

# Validate required arguments
if [ -z "$SOURCE_ENV" ] || [ -z "$TARGET_ENV" ]; then
    print_error "Source and target environments are required"
    usage
fi

# Validate that source and target are different
if [ "$SOURCE_ENV" = "$TARGET_ENV" ]; then
    print_error "Source and target environments must be different"
    exit 1
fi

# Check if gh CLI is installed
if ! command -v gh &> /dev/null; then
    print_error "GitHub CLI (gh) is not installed. Please install it first:"
    echo "  https://cli.github.com/"
    exit 1
fi

# Verify authentication (must be checked before adding -R flag)
if ! gh auth status > /dev/null 2>&1; then
    print_error "Not authenticated with GitHub CLI. Please run: gh auth login"
    exit 1
fi

# Build gh command with optional repo flag (using array for proper argument handling)
declare -a GH_CMD=("gh")
if [ -n "$REPO" ]; then
    GH_CMD+=("-R" "$REPO")
fi

print_info "Starting to clone environment configuration"
print_info "Source environment: $SOURCE_ENV"
print_info "Target environment: $TARGET_ENV"
echo ""

# Validate that environments exist
print_info "Validating environments..."

# Check if source environment exists
if ! "${GH_CMD[@]}" secret list --env "$SOURCE_ENV" > /dev/null 2>&1; then
    print_error "Source environment '$SOURCE_ENV' does not exist or is not accessible"
    exit 1
fi
print_info "✓ Source environment '$SOURCE_ENV' exists"

# Check if target environment exists
if ! "${GH_CMD[@]}" secret list --env "$TARGET_ENV" > /dev/null 2>&1; then
    print_error "Target environment '$TARGET_ENV' does not exist or is not accessible"
    exit 1
fi
print_info "✓ Target environment '$TARGET_ENV' exists"

echo ""

# Counter for copied items
SECRETS_COUNT=0
VARIABLES_COUNT=0
ERRORS_COUNT=0

# Clone secrets
print_info "Cloning secrets from $SOURCE_ENV to $TARGET_ENV..."
print_warning "Note: Secret VALUES cannot be read via CLI for security reasons"
print_info "Creating secret placeholders (you must fill values manually)..."

# Cache existing secrets in target to avoid overwriting unless --replace
mapfile -t TARGET_SECRETS < <("${GH_CMD[@]}" secret list --env "$TARGET_ENV" --json name -q '.[].name' 2>/dev/null)

secret_exists() {
    local name="$1"
    for s in "${TARGET_SECRETS[@]}"; do
        [[ "$s" == "$name" ]] && return 0
    done
    return 1
}

mapfile -t SECRETS_ARRAY < <("${GH_CMD[@]}" secret list --env "$SOURCE_ENV" --json name -q '.[].name' 2>&1)

if [ ${#SECRETS_ARRAY[@]} -eq 0 ]; then
    print_warning "No secrets found in $SOURCE_ENV environment"
else
    for secret in "${SECRETS_ARRAY[@]}"; do
        if [ -n "$secret" ]; then
            if ! $REPLACE && secret_exists "$secret"; then
                print_warning "Skipped secret '$secret' (already exists in target; use --replace to overwrite)"
                continue
            fi

            # Create secret with placeholder value (user must fill in the actual value)
            "${GH_CMD[@]}" secret set "$secret" --env "$TARGET_ENV" --body "PLACEHOLDER_CHANGE_ME" > /dev/null 2>&1

            if [ $? -eq 0 ]; then
                if $REPLACE; then
                    print_info "✓ Secret placeholder overwritten: $secret (update value manually)"
                else
                    print_info "✓ Secret placeholder created: $secret (update value manually)"
                fi
                ((SECRETS_COUNT++))
            else
                print_error "Failed to create secret '$secret'"
                ((ERRORS_COUNT++))
            fi
        fi
    done
    echo ""
    print_warning "IMPORTANT: All secrets have placeholder values!"
    print_warning "You MUST update each secret with the actual value from production environment"
    print_warning "Update them in: Settings → Environments → development → Environment secrets"
fi

echo ""

# Clone variables
print_info "Cloning variables from $SOURCE_ENV to $TARGET_ENV..."

mapfile -t VARIABLES_ARRAY < <("${GH_CMD[@]}" variable list --env "$SOURCE_ENV" --json name -q '.[].name' 2>&1)

# Cache existing variables in target to avoid overwriting unless --replace
mapfile -t TARGET_VARIABLES < <("${GH_CMD[@]}" variable list --env "$TARGET_ENV" --json name -q '.[].name' 2>/dev/null)

variable_exists() {
    local name="$1"
    for v in "${TARGET_VARIABLES[@]}"; do
        [[ "$v" == "$name" ]] && return 0
    done
    return 1
}

if [ ${#VARIABLES_ARRAY[@]} -eq 0 ]; then
    print_warning "No variables found in $SOURCE_ENV environment"
else
    for variable in "${VARIABLES_ARRAY[@]}"; do
        if [ -n "$variable" ]; then
            if ! $REPLACE && variable_exists "$variable"; then
                print_warning "Skipped variable '$variable' (already exists in target; use --replace to overwrite)"
                continue
            fi
            var_value=$("${GH_CMD[@]}" variable get "$variable" --env "$SOURCE_ENV" 2>&1)

            if [ $? -ne 0 ]; then
                print_error "Failed to read variable '$variable'"
                ((ERRORS_COUNT++))
                continue
            fi

            "${GH_CMD[@]}" variable set "$variable" --env "$TARGET_ENV" --body "$var_value" > /dev/null 2>&1

            if [ $? -eq 0 ]; then
                print_info "✓ Variable copied: $variable"
                ((VARIABLES_COUNT++))
            else
                print_error "Failed to copy variable '$variable'"
                ((ERRORS_COUNT++))
            fi
        fi
    done
fi

echo ""
echo "=========================================="
print_info "Clone completed!"
echo "Secrets created: $SECRETS_COUNT with placeholder values"
echo "Variables copied: $VARIABLES_COUNT"
if [ $ERRORS_COUNT -gt 0 ]; then
    print_error "Errors encountered: $ERRORS_COUNT"
else
    print_info "All operations completed successfully!"
fi
echo "=========================================="

exit 0
