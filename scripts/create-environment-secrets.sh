#!/bin/bash

# Create GitHub environment secrets or variables from a .env file
# Usage: ./create-environment-secrets.sh -e ENV_NAME -f FILE [--secret|--var] [-r REPO]

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_info() {
    echo -e "${GREEN}ℹ️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

usage() {
    echo "Usage: $0 -e ENV_NAME -f ENV_FILE -r REPO_OWNER/REPO_NAME [--secret|--var]"
    echo ""
    echo "Options:"
    echo "  -e ENV_NAME              Target environment name (required)"
    echo "  -f FILE                  Path to .env file (required)"
    echo "  -r REPO_OWNER/REPO_NAME  Repository (required)"
    echo "  --secret                 Create as secrets (required: choose --secret or --var)"
    echo "  --var                    Create as variables (required: choose --secret or --var)"
    echo "  -h                       Display this help message"
    echo ""
    echo "Example:"
    echo "  $0 -e production -f .env -r owner/repo --secret"
    echo "  $0 -e development -f .env.dev -r owner/repo --var"
    exit 1
}

# Defaults
ENV_NAME=""
ENV_FILE=""
REPO=""
TYPE=""  # required: must specify --secret or --var

# Parse long flags first
args=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --secret)
            TYPE="secret"
            shift
            ;;
        --var)
            TYPE="variable"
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

# Parse short options
while getopts "e:f:r:h" opt; do
    case $opt in
        e) ENV_NAME="$OPTARG" ;;
        f) ENV_FILE="$OPTARG" ;;
        r) REPO="$OPTARG" ;;
        h) usage ;;
        *) usage ;;
    esac
done

# Validate required arguments
if [[ -z "$ENV_NAME" ]]; then
    print_error "Environment name is required (-e)"
    usage
fi

if [[ -z "$ENV_FILE" ]]; then
    print_error "Env file is required (-f)"
    usage
fi

if [[ -z "$REPO" ]]; then
    print_error "Repository is required (-r)"
    usage
fi

if [[ -z "$TYPE" ]]; then
    print_error "Type is required (--secret or --var)"
    usage
fi

if [[ ! -f "$ENV_FILE" ]]; then
    print_error "File not found: $ENV_FILE"
    exit 1
fi

# Check gh CLI
if ! command -v gh &> /dev/null; then
    print_error "GitHub CLI (gh) is not installed. Install it from: https://cli.github.com/"
    exit 1
fi

if ! gh auth status > /dev/null 2>&1; then
    print_error "Not authenticated with GitHub CLI. Run: gh auth login"
    exit 1
fi

# Build gh command
declare -a GH_CMD=("gh" "-R" "$REPO")

print_info "Reading from: $ENV_FILE"
print_info "Target repository: $REPO"
print_info "Target environment: $ENV_NAME"
print_info "Creating as: ${TYPE}s"
echo ""

# Check and create environment if needed
print_info "Checking environment..."
if ! gh api "repos/$REPO/environments/$ENV_NAME" > /dev/null 2>&1; then
    print_warning "Environment '$ENV_NAME' does not exist. Creating..."
    if gh api -X PUT "repos/$REPO/environments/$ENV_NAME" > /dev/null 2>&1; then
        print_info "✓ Created environment '$ENV_NAME'"
    else
        print_error "Failed to create environment '$ENV_NAME'"
        print_error "Ensure you have admin access to the repository"
        exit 1
    fi
else
    print_info "✓ Environment '$ENV_NAME' exists"
fi
echo ""

# Parse .env file (ignore comments, blank lines, and lines without '=')
declare -A entries
while IFS= read -r line; do
    # Skip comments and empty lines
    [[ "$line" =~ ^[[:space:]]*# ]] && continue
    [[ -z "${line// }" ]] && continue

    # Skip lines without '='
    [[ ! "$line" =~ = ]] && continue

    # Extract key and value
    key="${line%%=*}"
    value="${line#*=}"

    # Trim whitespace from key
    key="${key// }"

    # Skip if key is empty
    [[ -z "$key" ]] && continue

    entries["$key"]="$value"
done < "$ENV_FILE"

if [[ ${#entries[@]} -eq 0 ]]; then
    print_warning "No valid entries found in $ENV_FILE"
    exit 0
fi

print_info "Found ${#entries[@]} entries to create"
echo ""

# Create secrets or variables
SUCCESS_COUNT=0
ERROR_COUNT=0

for key in "${!entries[@]}"; do
    value="${entries[$key]}"

    if [[ "$TYPE" == "secret" ]]; then
        "${GH_CMD[@]}" secret set "$key" --env "$ENV_NAME" --body "$value" > /dev/null 2>&1
    else
        "${GH_CMD[@]}" variable set "$key" --env "$ENV_NAME" --body "$value" > /dev/null 2>&1
    fi

    if [[ $? -eq 0 ]]; then
        print_info "✓ Created $TYPE: $key"
        ((SUCCESS_COUNT++))
    else
        print_error "Failed to create $TYPE: $key"
        ((ERROR_COUNT++))
    fi
done

echo ""
echo "=========================================="
print_info "Operation completed!"
echo "${TYPE^}s created: $SUCCESS_COUNT"
if [[ $ERROR_COUNT -gt 0 ]]; then
    print_error "Errors encountered: $ERROR_COUNT"
    exit 1
else
    print_info "All operations successful!"
fi
echo "=========================================="

exit 0
