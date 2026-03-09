#!/bin/bash

set -e

PATTERN="${1:-}"
NAMESPACE="${2:-default}"

if [ -z "$PATTERN" ]; then
  echo "Usage: $0 <pattern> [namespace]"
  echo "Example1: $0 'secret-app-*' production"
  echo ""
  echo "Example2: ./delete-k8s-secrets-by-pattern.sh 'appss-back-p-secrets-bkp*' appss-back-p"
  exit 1
fi

echo "🔍 Searching for secrets matching pattern: $PATTERN in namespace: $NAMESPACE"

SECRETS=$(kubectl get secrets -n "$NAMESPACE" -o jsonpath='{.items[*].metadata.name}' | tr ' ' '\n' | grep -E "^${PATTERN//\*/.*}$" || true)

if [ -z "$SECRETS" ]; then
  echo "✅ No secrets found matching pattern: $PATTERN"
  exit 0
fi

echo "📋 Found secrets:"
echo "$SECRETS"
echo ""

read -p "⚠️  Delete these secrets? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
  echo "❌ Aborted"
  exit 0
fi

echo ""
echo "🗑️  Deleting secrets..."

while IFS= read -r secret; do
  kubectl delete secret "$secret" -n "$NAMESPACE"
  echo "  ✅ Deleted: $secret"
done <<< "$SECRETS"

echo ""
echo "✅ All matching secrets deleted"
