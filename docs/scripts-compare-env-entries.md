# Compare Environment Entries

Compare entries in a `.env-secrets` file with GitHub environment secrets/variables to identify missing or extra entries.

## Requirements
- GitHub CLI (`gh`) installed and authenticated
- Read access to the target repository

## Usage

```bash
./scripts/compare-env-entries.sh -e ENV_NAME [-r REPO_OWNER/REPO_NAME] [-f PATH_TO_ENV_SECRETS]
```

## Options

| Option | Required | Description |
|--------|----------|-------------|
| `-e ENV_NAME` | ✅ Yes | GitHub environment name to check |
| `-r REPO` | No | Repository in format `owner/repo` (uses current repo if not specified) |
| `-f FILE` | No | Path to `.env-secrets` file (default: `.env-secrets`) |

## Examples

**Compare with production environment:**
```bash
./scripts/compare-env-entries.sh -e production
```

**Compare with custom file and repository:**
```bash
./scripts/compare-env-entries.sh -e development -f .env-secrets-dev -r engagementlabs/myapp
```

## What it does
- Reads variable names from `.env-secrets` file
- Fetches secrets and variables from specified GitHub environment
- Reports:
  - ✅ Variables present in both `.env-secrets` and GitHub
  - ⚠️ Variables missing from GitHub environment
  - ℹ️ Variables in GitHub but not in `.env-secrets`
- Useful for auditing and ensuring consistency before deployment
