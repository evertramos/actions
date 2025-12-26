# Clone Environment Secrets

Clone GitHub Secrets and Variables from one environment to another within the same repository.

## Requirements
- GitHub CLI (`gh`) installed and authenticated

## Usage

```bash
./scripts/clone-environment-secrets.sh -s SOURCE_ENV -t TARGET_ENV [-r REPO_OWNER/REPO_NAME] [--replace]
```

## Options

| Option | Required | Description |
|--------|----------|-------------|
| `-s SOURCE_ENV` | ✅ Yes | Source environment name (e.g., `production`) |
| `-t TARGET_ENV` | ✅ Yes | Target environment name (e.g., `development`) |
| `-r REPO` | No | Repository in format `owner/repo` (uses current repo if not specified) |
| `--replace` | No | Overwrite existing secrets/variables in target environment |

## Examples

**Clone from production to development:**
```bash
./scripts/clone-environment-secrets.sh -s production -t development
```

**Clone with specific repository:**
```bash
./scripts/clone-environment-secrets.sh -s production -t staging -r engagementlabs/myapp
```

**Clone and replace existing values:**
```bash
./scripts/clone-environment-secrets.sh -s production -t development --replace
```

## What it does
- Copies all secrets from source environment to target environment
- Copies all variables from source environment to target environment
- Skips existing entries unless `--replace` is specified
- Shows summary of copied items
