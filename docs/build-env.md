# Build Environment File Action 📋

Builds a `.env` file from a list of environment variable names (`.env-secrets`) and GitHub Secrets/Variables.

## Usage

**1. Create `.env-secrets` file in your repository:**

```
DATABASE_URL
API_KEY
STRIPE_SECRET
NODE_ENV
```

**2. Use the action in your workflow:**

```yaml
name: Deploy

on: push

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      
      - name: Build .env file
        uses: engagementlabs/actions/.github/actions/build-env@main
        with:
          secrets-json: ${{ toJSON(secrets) }}
          vars-json: ${{ toJSON(vars) }}
      
      - name: Deploy application
        run: |
          # Your .env file is now available
          npm run deploy
```

## Inputs

| Input | Required | Default | Description |
|-------|----------|---------|-------------|
| `secrets-json` | Yes | - | JSON with all secrets (use `toJSON(secrets)`) |
| `vars-json` | Yes | - | JSON with all variables (use `toJSON(vars)`) |
| `env-secrets-file` | No | `.env-secrets` | Path to file with environment variable names |

## Outputs

| Output | Description |
|--------|-------------|
| `env-file` | Path to generated `.env` file (always `.env`) |

## Security Features 🔒

- Secrets are never exposed in logs
- Temporary files use restricted permissions (chmod 600)
- Files are built in secure temporary directory
- Atomic file operations prevent race conditions
- Command echoing disabled (`set +x`)
- Memory cleanup after each variable
