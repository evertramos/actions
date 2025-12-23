# Application Security 🛡️

Reusable action to execute security analysis on applications using multiple SAST (Static Application Security Testing) tools and secret detection.

## Objective 🎯

Execute automated security analysis on source code to identify:
- **Secrets** exposed in code (Gitleaks)
- **Security vulnerabilities** (SAST with Semgrep and Horusec)
- **Vulnerable dependencies** (Trivy - in development)

## Inputs 📝

| Input | Required | Type | Default | Description |
|-------|:--------:|:----:|:-------:|-------------|
| `working-directory` | ❌ | string | - | Directory to execute the analysis |

## Tools Used 🔧

### 1. **Gitleaks** - Secret Detection 🔑
- Detects exposed credentials, tokens and secrets
- Generates JSON report

### 2. **Semgrep** - SAST ∞
- Static code analysis
- Configurable by language
- Generates JSON report

### 3. **Horusec** - SAST 👁️
- Multi-language vulnerability analysis
- Detects security flaws in code
- Generates JSON report

### 4. **Trivy** - Dependency Analysis ⬢
- Vulnerability scan in dependencies

## Generated Artifacts 📦

The Action generates the following artifacts:
- `gitleaks-report-json` - Gitleaks report
- `semgrep-report-json` - Semgrep report
- `horusec-report-json-timestamp` - Horusec report
- `trivy-fs-report-json` - Trivy report *(when enabled)*

## How to Use 🚀

### Basic Example (Generic)
```yaml
name: Security Analysis

on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]
  workflow_dispatch:

jobs:
  security-scan:
    uses: engagementlabs/actions/.github/workflows/appsec.yml@main
```

### Custom Example (With Parameters)
```yaml
name: Security Analysis

on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]
  workflow_dispatch:

jobs:
  security-scan:
    uses: engagementlabs/actions/.github/workflows/appsec.yml@main
    with:
      working-directory: 'src'
```
