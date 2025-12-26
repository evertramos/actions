# Create Environment Secrets

Create GitHub environment secrets or variables from a `.env` file with key=value pairs.

## Requirements
- GitHub CLI (`gh`) installed and authenticated
- Write access to the target repository

## Usage

```bash
./scripts/create-environment-secrets.sh -e ENV_NAME -f ENV_FILE -r REPO_OWNER/REPO_NAME [--secret|--var]
```

## Options

| Option | Required | Description |
|--------|----------|-------------|
| `-e ENV_NAME` | ✅ Yes | Target environment name |
| `-f FILE` | ✅ Yes | Path to `.env` file with `KEY=VALUE` pairs |
| `-r REPO` | ✅ Yes | Repository in format `owner/repo` |
| `--secret` | ✅* Yes* | Create as GitHub secrets (sensitive data) |
| `--var` | ✅* Yes* | Create as GitHub variables (public settings) |

*Choose either `--secret` or `--var`, not both.

## Examples

**Create secrets from .env file:**
```bash
./scripts/create-environment-secrets.sh -e production -f .env -r engagementlabs/myapp --secret
```

**Create variables from different file:**
```bash
./scripts/create-environment-secrets.sh -e development -f .env.dev -r engagementlabs/myapp --var
```

## What it does
- Reads `KEY=VALUE` pairs from the specified `.env` file
- Creates each entry in the specified GitHub environment
- Uses `--secret` for sensitive data (passwords, tokens, API keys)
- Uses `--var` for public configuration (URLs, feature flags)
- Shows progress and summary of created entries

## Important Notes
- For secrets: values are encrypted and hidden in GitHub UI
- For variables: values are visible to anyone with read access
- Existing entries are **not** overwritten; use GitHub UI to update manually if needed
