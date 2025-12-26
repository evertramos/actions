# Deploy Docker Applications with .env file from GitHub Secrets/Vars 🚀

Set of actions to build `.env` file, configure SSH keys and publish .env file to remote servers securely and automatically, and build your docker application using docker compose.

## Objective 🎯

Automate environment variable deployment:
- **Build .env** from GitHub Secrets/Variables
- **Configure SSH** for secure server access
- **Automatic backup** of previous .env on server
- **Publish .env** to remote server
- **Update app image** on remote server
- **Restart your container** on remote server (using docker compose)

## Initial Setup 📋

### 1. Copy `.env-secrets` file to your repository

Copy the example file to your repository root. Here is a link to the example file:

[.env-secrets](https://github.com/engagementlabs/actions/blob/main/docs/examples/.env-secrets)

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

> **⚠️ [IMPORTANT]** Make sure to:
> - Add only the variable NAME, **without value**
> - One variable per line
> - Lines starting with '#' are comments and will be ignored
> - Empty lines are ignored
> - Do not use equal sign ('=') at the end

### 2. Add Secrets/Variables using GitHub Environments

In GitHub there are secrets and variables for the organization, for the repository and for each environment
in your repo. You may choose which one to use.

We suggest always using environments since you may want to have DB info for production, another for
development, staging and so on.


#### Creating each environment and adding Secrets/Variables:

1. In your repo, go to **Settings** > **Environments**
2. Click on the environment (or create a new one)
3. Under **Environment secrets**, add each secret listed in `.env-secrets`
4. Under **Environment variables**, add public variables listed in `.env-secrets`

> **⚠️ [IMPORTANT]** Make sure to add as variables only the content that can be read by anyone who accesses
> the repo, and use secrets for sensitive information such as passwords, tokens, private URLs etc.

### 3. Configure SSH on GitHub Environments

In order to access a server we use the SSH protocol. You must pass your host, user, private key,
and optionally, your public key that will be used to validate your private key.

#### Add these values to:

1. Go to **Settings** → **Environments** → Select environment
2. Add `SSH_PRIVATE_KEY` to **secrets** with your private key:
   ```bash
   cat ~/.ssh/deploy_key
   ```
3. Add `SSH_USER` to **secrets** with your host username:
   ```bash
   username
   ```
  > Never use the 'root' user on your servers
4. Add `SSH_HOST` to **variables** with your host name or IP address:
   ```bash
   yourhost.com
   ```
5. Add `SSH_PUBLIC_KEY` to **variables** (optional, for validation):
   ```bash
   cat ~/.ssh/deploy_key.pub
   ```

### 4. Deploy your application

This deployment uses the current git repo to update the application with `git pull`.
You must have a Dockerfile and a Docker Compose file for each environment in the root folder.
If you use the default values as shown below, you don't need to specify the Docker Compose file names:

```yaml
- name: Deploy application
  uses: engagementlabs/actions/.github/actions/deploy-docker-app@main
  with:
    ssh-user: ${{ secrets.SSH_USER }}
    ssh-host: ${{ secrets.SSH_HOST }}
    app-directory: /opt/server/sites/${{ vars.APP_DOMAIN }}/src
    git-branch: ${{ github.ref_name }}
    environment: ${{ github.ref_name == 'main' && 'production' || 'dev' }}
    compose-file-dev: 'docker-compose.develop.yml'  # Optional
    compose-file-prod: 'docker-compose.yml'         # Optional
```

> In our example we use the APP_DOMAIN variable as the site path

### 5. Add the lines below to your .gitignore ⚠️

These lines will ensure all files starting with .env (backups) are ignored, while allowing specific files to be commited:

```env
.env*
!.env-secrets
!.env.example
```

## How to Use 🎯

### Complete example

```yaml
name: Deploy app to server xyz

# 📖 How to add variables:
# 1. Add the variable NAME to the .env-secrets file at the project root
# 2. Configure the value in GitHub Secrets (sensitive data) or Variables (settings)
# 3. The deploy will automatically fetch and create the .env on the server
#
# 🚀 100% Dynamic - no need to modify this workflow!

on:
  workflow_dispatch:
  push:
    branches:
      - main
      - dev

jobs:
  deploy:
    runs-on: self-hosted
    # This line below will get production environment if branch is 'main'
    environment: ${{ github.ref_name == 'main' && 'production' || 'development' }}

    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Build .env file
        uses: engagementlabs/actions/.github/actions/build-env@main
        with:
          secrets-json: ${{ toJSON(secrets) }}
          vars-json: ${{ toJSON(vars) }}
          continue-on-missing: 'true' # Optional
          env-secrets-file: '.env-secrets' # Optional

      - name: Setup SSH
        uses: engagementlabs/actions/.github/actions/setup-ssh@main
        with:
          ssh-private-key: ${{ secrets.SSH_PRIVATE_KEY }}
          ssh-host: ${{ secrets.SSH_HOST }}
          ssh-public-key: ${{ vars.SSH_PUBLIC_KEY }} # Optional

      - name: Deploy .env file
        uses: engagementlabs/actions/.github/actions/deploy-env@main
        with:
          ssh-user: ${{ secrets.SSH_USER }}
          ssh-host: ${{ secrets.SSH_HOST }}
          env-file: .env
          remote-path: /opt/server/temp/autoenv/.env

      - name: Deploy application
        uses: engagementlabs/actions/.github/actions/deploy-docker-app@main
        with:
          ssh-user: ${{ secrets.SSH_USER }}
          ssh-host: ${{ secrets.SSH_HOST }}
          app-directory: /opt/server/sites/${{ vars.APP_DOMAIN }}/src
          git-branch: ${{ github.ref_name }}
          environment: ${{ github.ref_name == 'main' && 'production' || 'dev' }}
          compose-file-dev: 'docker-compose.develop.yml' # Optional
          compose-file-prod: 'docker-compose.yml' # Optional

      # ⚠️ **IMPORTANT** ALWAYS REMEMBER TO CLEAN UP AFTER YOU RAN YOUR PIPELINE
      - name: Cleanup SSH
        if: always()
        run: |
          rm -f ~/.ssh/id_rsa
          rm -f .env
```

