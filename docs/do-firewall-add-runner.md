# DigitalOcean Firewall - Add Runner IP

Action that installs `doctl`, retrieves the GitHub Actions runner's public IP and adds a temporary inbound TCP rule to a DigitalOcean firewall.

Useful for workflows that need to SSH into a server protected by a DigitalOcean firewall, where the runner IP is dynamic and unknown in advance.

## Objective

- **Install and authenticate** `doctl` using a DigitalOcean API token
- **Retrieve the runner's public IP** via `api.ipify.org`
- **Add an inbound TCP rule** to a named DigitalOcean firewall

## Initial Setup

### 1. Create a DigitalOcean API Token

1. Go to **DigitalOcean** → **API** → **Tokens**
2. Generate a token with **Read** and **Write** scopes
3. Add it to GitHub as a secret named `DIGITALOCEAN_ACCESS_TOKEN`:
   - **Settings** → **Environments** → Select environment → **Secrets** → Add `DIGITALOCEAN_ACCESS_TOKEN`

### 2. Ensure the firewall exists in DigitalOcean

The action finds the firewall **by name**. The firewall must already exist before the workflow runs.

By convention, the firewall name matches the repository name. Use `${{ github.event.repository.name }}` directly — no extra step needed. You may use any name as long as it is passed to the `firewall-name` input.

### 3. Firewall cleanup after the pipeline

This action only **adds** a rule. It does not remove it.

> **⚠️ [IMPORTANT]** Always use the paired action `do-firewall-remove-runner` at the end of your workflow to remove the runner IP, otherwise rules will accumulate over time.

```yaml
- name: Remove runner IP from firewall
  if: always()
  uses: engagementlabs/actions/.github/actions/do-firewall-remove-runner@main
  with:
    do-token: ${{ secrets.DIGITALOCEAN_ACCESS_TOKEN }}
    firewall-id: ${{ steps.open-firewall.outputs.firewall-id }}
    runner-ip: ${{ steps.open-firewall.outputs.runner-ip }}
```

See full documentation: [do-firewall-remove-runner.md](do-firewall-remove-runner.md)

### 4. Firewall rule propagation time

DigitalOcean Cloud Firewall applies rules **almost immediately** — typically within **1 to 5 seconds** after the `doctl` call returns.

In practice this is not a problem because the `setup-ssh` step (which runs next) already takes a few seconds to execute `ssh-keyscan` and establish the connection.

In rare cases of propagation delay, the SSH connection may fail on the first attempt. If you observe intermittent SSH failures right after this action, add a wait step between them:

```yaml
- name: Open firewall for runner
  id: open-firewall
  uses: engagementlabs/actions/.github/actions/do-firewall-add-runner@main
  with:
    do-token: ${{ secrets.DIGITALOCEAN_ACCESS_TOKEN }}
    firewall-name: ${{ github.event.repository.name }}

- name: Wait for firewall rule to propagate
  shell: bash
  run: sleep 5

- name: Setup SSH
  uses: engagementlabs/actions/.github/actions/setup-ssh@main
  with:
    ssh-private-key: ${{ secrets.SSH_PRIVATE_KEY }}
    ssh-host: ${{ secrets.SSH_HOST }}
```



## How to Use

### Inputs

| Input | Required | Default | Description |
|---|---|---|---|
| `do-token` | yes | — | DigitalOcean API token |
| `firewall-name` | yes | — | Name of the firewall to update |
| `port` | no | `22` | TCP port to open for the runner IP |

### Outputs

| Output | Description |
|---|---|
| `runner-ip` | Public IP of the GitHub Actions runner |
| `firewall-id` | ID of the DigitalOcean firewall that was updated |

### Minimal example

```yaml
- name: Open firewall for runner
  id: open-firewall
  uses: engagementlabs/actions/.github/actions/do-firewall-add-runner@main
  with:
    do-token: ${{ secrets.DIGITALOCEAN_ACCESS_TOKEN }}
    firewall-name: ${{ github.event.repository.name }}
```

## Complete workflow example

```yaml
name: Deploy app to server xyz

on:
  workflow_dispatch:
  push:
    branches:
      - main
      - dev

jobs:
  deploy:
    runs-on: ubuntu-latest
    environment: ${{ github.ref_name == 'main' && 'production' || 'development' }}

    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Build .env file
        uses: engagementlabs/actions/.github/actions/build-env@main
        with:
          secrets-json: ${{ toJSON(secrets) }}
          vars-json: ${{ toJSON(vars) }}

      - name: Open firewall for runner
        id: open-firewall
        uses: engagementlabs/actions/.github/actions/do-firewall-add-runner@main
        with:
          do-token: ${{ secrets.DIGITALOCEAN_ACCESS_TOKEN }}
          firewall-name: ${{ github.event.repository.name }}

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

      # ⚠️ **IMPORTANT** ALWAYS REMEMBER TO CLEAN UP AFTER YOUR PIPELINE
      - name: Remove runner IP from firewall
        if: always()
        uses: engagementlabs/actions/.github/actions/do-firewall-remove-runner@main
        with:
          do-token: ${{ secrets.DIGITALOCEAN_ACCESS_TOKEN }}
          firewall-id: ${{ steps.open-firewall.outputs.firewall-id }}
          runner-ip: ${{ steps.open-firewall.outputs.runner-ip }}

      - name: Cleanup .env
        if: always()
        run: rm -f .env
```
