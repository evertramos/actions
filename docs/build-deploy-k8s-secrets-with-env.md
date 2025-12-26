# Deploy Kubernetes Secrets from GitHub Secrets/Vars 🚀

Simple set of actions to create a Kubernetes secrest from GitHub Secrets/Variables and deploy safely.

## Objective 🎯
- Build `.env` from GitHub Secrets/Variables
- Generate `secret.yml` (Kubernetes Secret manifest)
- Backup existing Secret if present
- Apply the Secret to your target namespace
- Clean up temporary files

## Initial Setup 📋

### 1. Copy `.env-secrets` to your repo
Use the same pattern as Docker deployment:

[.env-secrets](https://github.com/engagementlabs/actions/blob/main/docs/examples/.env-secrets)

Example content (only variable names, one per line):
```
# Environment
ENVIRONMENT

# Database
DATABASE_URL
POSTGRES_USER
POSTGRES_PASSWORD
POSTGRES_DB

# API
API_URL
API_KEY
```

> ⚠️ Add only NAMES (no values). Comments `#` and empty lines are ignored.

### 2. Add Secrets/Variables in GitHub Environments
Configure your environment in GitHub and add values matching the names in `.env-secrets`.
- Use **Secrets** for sensitive data (passwords, tokens)
- Use **Variables** for public settings

## How to Use 🎯

### Minimal workflow
```yaml
name: Deploy to Digital Ocean

on:
  workflow_dispatch:
  push:
    branches:
      - main

jobs:
  deploy:
    runs-on: self-hosted
    environment: production-digital-ocean
    name: Deploy to Digital Ocean

    steps:
      - name: Verify and add GITHUB env variables
        env:
          K8S_APP_DEPLOYMENT: ${{ vars.K8S_APP_DEPLOYMENT }}
          K8S_NAMESPACE: ${{ vars.K8S_NAMESPACE }}
          REGISTRY_URL: ${{ secrets.REGISTRY_URL }}
          CLUSTER_NAME: ${{ vars.CLUSTER_NAME }}
        run: |

          # Validate required variables
          missing=0
          for v in K8S_APP_DEPLOYMENT K8S_NAMESPACE REGISTRY_URL CLUSTER_NAME; do
            val="${!v}"
            if [ -z "$val" ]; then
              echo "❌ Error: $v is not set"
              missing=1
            fi
          done
          if [ "$missing" -ne 0 ]; then
            exit 1
          fi

          # Populate GitHub env for use as $VAR in subsequent steps
          echo "K8S_APP_DEPLOYMENT=$K8S_APP_DEPLOYMENT" >> "$GITHUB_ENV"
          echo "K8S_NAMESPACE=$K8S_NAMESPACE" >> "$GITHUB_ENV"
          echo "REGISTRY_URL=$REGISTRY_URL" >> "$GITHUB_ENV"
          echo "CLUSTER_NAME=$CLUSTER_NAME" >> "$GITHUB_ENV"
          echo "REPO_NAME=${GITHUB_REPOSITORY##*/}" >> "$GITHUB_ENV"

      - name: Checkout code
        uses: actions/checkout@main

      - name: Install Digital Ocean CLI
        uses: digitalocean/action-doctl@v2
        with:
          token: ${{ secrets.ACCESS_TOKEN }}

      - name: Save DigitalOcean kubeconfig with short-lived credentials
        id: kubeconfig
        env:
          CLUSTER_NAME: ${{ vars.CLUSTER_NAME }}
        run: |
          echo "DEBUG: CLUSTER_NAME = '$CLUSTER_NAME'"

          if [ -z "$CLUSTER_NAME" ]; then
            echo "❌ Error: CLUSTER_NAME secret is not configured, please make sure to use the Digital Ocean cluster name in the 'CLUSTER_NAME' variable."
            exit 1
          fi

          doctl kubernetes cluster kubeconfig save --expiry-seconds 600 "$CLUSTER_NAME"

      - name: Build Kubernetes Secret
        id: build_secret
        uses: engagementlabs/actions/.github/actions/build-k8s-secret@main
        with:
          secrets-json: ${{ toJSON(secrets) }}
          vars-json: ${{ toJSON(vars) }}
          namespace: ${{ vars.K8S_NAMESPACE }}
          secret-name: "${{ vars.K8S_APP_SECRET }}"
          continue-on-missing: 'true'

      - name: Build container image
        run: docker build -t $REGISTRY_URL/$REPO_NAME:$GITHUB_SHA .

      - name: Tag image as latest
        run: docker tag $REGISTRY_URL/$REPO_NAME:$GITHUB_SHA $REGISTRY_URL/$REPO_NAME:latest

      - name: Log in to DigitalOcean Container Registry with short-lived credentials
        run: doctl registry login --expiry-seconds 1200

      - name: Push image to DigitalOcean Container Registry
        run: |
          docker push $REGISTRY_URL/$REPO_NAME:$GITHUB_SHA
          docker push $REGISTRY_URL/$REPO_NAME:latest

      - name: Update Kubernetes deployment with new image
        run: kubectl set image deployment/$K8S_APP_DEPLOYMENT $REPO_NAME=$REGISTRY_URL/$REPO_NAME:$GITHUB_SHA --namespace=$K8S_NAMESPACE

      - name: Verify deployment
        run: kubectl rollout status deployment/$K8S_APP_DEPLOYMENT --timeout=360s --namespace=$K8S_NAMESPACE
```

### Input Parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `secrets-json` | ✅ Yes | - | GitHub secrets as JSON (`toJSON(secrets)`) |
| `vars-json` | ✅ Yes | - | GitHub variables as JSON (`toJSON(vars)`) |
| `namespace` | ✅ Yes | - | **Kubernetes namespace where the Secret will be created** |
| `env-secrets-file` | No | `.env-secrets` | Path to file listing environment variable names |
| `secret-name` | No | `app-secrets` | Name of the Kubernetes Secret resource |
| `continue-on-missing` | No | `true` | Continue if some secrets/variables are missing |

> ⚠️ **IMPORTANT**: The `namespace` parameter is **required**. Make sure it exists in your cluster before running this action.

### What it does
- Reads `.env-secrets`, resolves values from GitHub Secrets/Variables
- Creates `.env` locally
- Generates `secret.yml` with `stringData` for each key
- If the Secret already exists, creates a sanitized backup in-cluster
- Applies `secret.yml` to the specified `namespace`
- Removes `.env` and `secret.yml` at the end

## Notes & Safety 🔒
- Composite actions automatically mask values that come from `secrets.*`
- No preview of secret contents is printed to logs
- Secret names are sanitized to RFC 1123 (lowercase, `a-z0-9.-`, max 253 chars)
- Backup names include timestamp + run id; if no Secret exists, backup is skipped with a warning

## Troubleshooting 🛠️
- "metadata.name: Invalid value": ensure `secret-name` is lowercase and short; the action sanitizes but inputs should still follow RFC 1123
- Missing variables: set `continue-on-missing: 'true'` to proceed and fix values later
- Permissions: ensure your runner has access to `kubectl` and the target cluster context
