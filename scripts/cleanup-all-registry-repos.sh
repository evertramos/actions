#!/bin/bash

set -e

DELETE="${1:-false}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🔍 Listing all repositories in registry..."
echo ""

echo "DEBUG: doctl version:"
doctl version
echo ""

echo "DEBUG: Raw output from doctl:"
doctl registry repository list --format Name --no-header
echo ""

mapfile -t repos < <(doctl registry repository list --format Name --no-header 2>/dev/null | awk '{print $1}' | grep -vE '^(Name|)$')

if [ ${#repos[@]} -eq 0 ]; then
  echo "✅ No repositories found"
  exit 0
fi

echo "📋 Found ${#repos[@]} repositories:"
for repo in "${repos[@]}"; do
  echo "  - $repo"
done
echo ""

if [ "$DELETE" = "true" ]; then
  echo "🗑️  Starting cleanup for all repositories..."
  echo ""
  
  for repo in "${repos[@]}"; do
    echo "Processing: $repo"
    REPO="$repo" "$SCRIPT_DIR/delete-registry-container.sh"
    echo ""
  done
  
  echo "✅ Cleanup completed for all repositories"
  echo ""
  echo "🧹 Running garbage collection..."
  doctl registry garbage-collection start --force
  echo "✅ Garbage collection started"
else
  echo "ℹ️  To delete old images, run: $0 true"
fi
