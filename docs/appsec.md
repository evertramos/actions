# Application Security 🔒

Reusable action to execute security analysis on applications using multiple SAST (Static Application Security Testing) tools and secret detection.

## 🎯 Objective

Execute automated security analysis on source code to identify:
- **Secrets** exposed in code (Gitleaks)
- **Security vulnerabilities** (SAST with Semgrep and Horusec)
- **Vulnerable dependencies** (Trivy - in development)

## 📋 Inputs

| Input | Required | Type | Default | Description |
|-------|----------|------|---------|-------------|
| `working-directory` | ✅ | string | - | Directory where to execute the analysis |
| `file-patterns` | ❌ | string | `**/*` | File patterns for scan (e.g.: `**/*.java`, `**/*.py`) |
| `semgrep-config` | ❌ | string | `p/ci` | Semgrep configuration (e.g.: `p/java`, `p/python`, `p/javascript`) |

## 🔧 Tools Used

### 1. **Gitleaks** - Secret Detection
- Detects exposed credentials, tokens and secrets
- Generates JSON report
- Version: v8.28.0

### 2. **Semgrep** - SAST
- Static code analysis
- Configurable by language
- Generates JSON report

### 3. **Horusec** - SAST
- Multi-language vulnerability analysis
- Detects security flaws in code
- Generates JSON report

### 4. **Trivy** - Dependency Analysis *(in development)*
- Vulnerability scan in dependencies
- Currently disabled (`if: false`)

## 📦 Generated Artifacts

The Action generates the following artifacts:
- `gitleaks-report-json` - Gitleaks report
- `semgrep-report-json` - Semgrep report  
- `horusec-report-json-timestamp` - Horusec report
- `trivy-fs-report-json` - Trivy report *(when enabled)*

## 🚀 How to Use

### Basic Example (Generic)
```yaml
name: Security Analysis

on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]
  workflow_dispatch:

jobs:
  security-scan:
    uses: engagementlabs/actions/.github/workflows/seguranca-aplicacoes.yml@main
    with:
      working-directory: "src"
```

### Example for Java
```yaml
jobs:
  security-java:
    uses: engagementlabs/actions/.github/workflows/appsec.yml@main
    with:
      working-directory: "src/main/java"
      file-patterns: "**/*.java"
      semgrep-config: "p/java"
```

### Example for Python
```yaml
jobs:
  security-python:
    uses: engagementlabs/actions/.github/workflows/appsec.yml@main
    with:
      working-directory: "."
      file-patterns: "**/*.py"
      semgrep-config: "p/python"
```

### Example for JavaScript/TypeScript
```yaml
jobs:
  security-js:
    uses: engagementlabs/actions/.github/workflows/appsec.yml@main
    with:
      working-directory: "src"
      file-patterns: "**/*.{js,ts,jsx,tsx}"
      semgrep-config: "p/javascript"
```

## 📊 Semgrep Configurations by Language

| Language | Configuration | File Patterns |
|-----------|--------------|-------------------|
| Java | `p/java` | `**/*.java` |
| Python | `p/python` | `**/*.py` |
| JavaScript | `p/javascript` | `**/*.{js,jsx}` |
| TypeScript | `p/typescript` | `**/*.{ts,tsx}` |
| C# | `p/csharp` | `**/*.cs` |
| Go | `p/golang` | `**/*.go` |
| PHP | `p/php` | `**/*.php` |
| Ruby | `p/ruby` | `**/*.rb` |

## ⚠️ Notes

- **Trivy** is temporarily disabled due to execution time
- All reports are generated in JSON format for integration with analysis tools
- **Gitleaks** and **Horusec** are executed regardless of language
- **Semgrep** can be configured for specific languages or use `p/ci` (generic)

## 🔍 Next Steps

- [ ] Enable Trivy after performance optimization
- [ ] Add support for more Semgrep configurations
- [ ] Integration with DefectDojo for report centralization