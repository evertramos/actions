# Deploy Environment 🚀

Set of actions to build `.env` files, configure SSH keys and publish environments to remote servers securely and automatically.

## Objective 🎯

Automate environment variable deployment:
- **Build .env** from GitHub Secrets/Variables
- **Configure SSH** for secure server access
- **Automatic backup** of previous .env on server
- **Publish .env** to remote server

## Initial Setup 📋

### 1. Copy `.env-secrets` file to your repository

Copy the example file to your repository root:

```bash
cp docs/examples/.env-secrets .env-secrets
```

Your `.env-secrets` defines WHICH variables will be read from GitHub. Example:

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

# Redis
REDIS_HOST
REDIS_PORT
REDIS_PASSWORD
```

### 2. Add Secrets/Variables using GitHub Environments

This repository uses **GitHub Environments** to manage secrets and variables per deployment environment (development, staging, production, etc).

**For each environment, add your Secrets/Variables:**

1. Go to **Settings** → **Environments**
2. Click on the environment (or create a new one)
3. Under **Environment secrets**, add each secret listed in `.env-secrets`
4. Under **Environment variables**, add public variables

**Example environments:**
- `development` - for dev deployments
- `staging` - for staging deployments
- `production` - for production deployments

**Example of Secrets per environment:**
- `DATABASE_URL`: `postgresql://user:pass@dev-host:5432/db` (development)
- `DATABASE_URL`: `postgresql://user:pass@prod-host:5432/db` (production)
- `API_KEY`: `sk_test_xxxxxxxxxxxx` (development)
- `API_KEY`: `sk_live_xxxxxxxxxxxx` (production)

**Example of Variables per environment:**
- `ENVIRONMENT`: `development`
- `ENVIRONMENT`: `production`

### 3. Configure SSH on GitHub Environments

Add SSH keys for each environment:

1. Go to **Settings** → **Environments** → Select environment
2. Add `SSH_PRIVATE_KEY` secret with your private key:
   ```bash
   cat ~/.ssh/deploy_key
   ```
3. Add `SSH_PUBLIC_KEY` secret (optional, for validation):
   ```bash
   cat ~/.ssh/deploy_key.pub
   ```

## How to Use 🎯

### Action 1: Build Environment 📄

Reads `.env-secrets` and builds `.env` with values from GitHub.

```yaml
- name: Build .env file
  id: build-env
  uses: engagementlabs/actions/.github/actions/build-env@main
  with:
    secrets-json: ${{ toJSON(secrets) }}
    vars-json: ${{ toJSON(vars) }}
    env-secrets-file: '.env-secrets'
    continue-on-missing: false

- name: Verify .env was created
  run: ls -la .env
```

**Inputs:**

| Input | Required | Default | Description |
|-------|:--------:|:-------:|-------------|
| `secrets-json` | ✅ | - | Use `${{ toJSON(secrets) }}` |
| `vars-json` | ✅ | - | Use `${{ toJSON(vars) }}` |
| `env-secrets-file` | ❌ | `.env-secrets` | Path to file with variable names |
| `continue-on-missing` | ❌ | `false` | Continue if variables are missing |

**Outputs:**
- `env-file` - Path to generated `.env` file

### Action 2: Setup SSH 🔑

Configures SSH key on runner to access server.

```yaml
- name: Setup SSH
  uses: engagementlabs/actions/.github/actions/setup-ssh@main
  with:
    ssh-private-key: ${{ secrets.SSH_PRIVATE_KEY }}
    ssh-host: deploy.example.com
    ssh-public-key: ${{ secrets.SSH_PUBLIC_KEY }}
```

**Inputs:**

| Input | Required | Description |
|-------|:--------:|-------------|
| `ssh-private-key` | ✅ | Private key (GitHub Secret) |
| `ssh-host` | ✅ | Server host (ex: `example.com`) |
| `ssh-public-key` | ❌ | Public key for validation |

### Action 3: Deploy Environment 🌐

Backs up previous `.env` and publishes new one.

```yaml
- name: Deploy .env to server
  uses: engagementlabs/actions/.github/actions/deploy-env@main
  with:
    ssh-user: ubuntu
    ssh-host: deploy.example.com
    env-file: .env
    remote-path: /app/.env
```

**Inputs:**

| Input | Required | Default | Description |
|-------|:--------:|:-------:|-------------|
| `ssh-user` | ✅ | - | SSH user (ex: `ubuntu`) |
| `ssh-host` | ✅ | - | Server host |
| `env-file` | ❌ | `.env` | Local file to send |
| `remote-path` | ✅ | - | Path on server (ex: `/app/.env`) |

## Complete Example 🎬

Workflow that builds, configures SSH and deploys:

```yaml
name: Deploy to Production

on:
  push:
    branches: [main]
  workflow_dispatch:

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Build .env file
        id: build-env
        uses: engagementlabs/actions/.github/actions/build-env@main
        with:
          secrets-json: ${{ toJSON(secrets) }}
          vars-json: ${{ toJSON(vars) }}
          env-secrets-file: '.env-secrets'

      - name: Setup SSH
        uses: engagementlabs/actions/.github/actions/setup-ssh@main
        with:
          ssh-private-key: ${{ secrets.SSH_PRIVATE_KEY }}
          ssh-host: deploy.example.com
          ssh-public-key: ${{ secrets.SSH_PUBLIC_KEY }}

      - name: Deploy .env to server
        uses: engagementlabs/actions/.github/actions/deploy-env@main
        with:
          ssh-user: ubuntu
          ssh-host: deploy.example.com
          env-file: .env
          remote-path: /app/.env
```
