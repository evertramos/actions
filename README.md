# Reusable Github Actions

## 1. Application Security 🛡️
Executes automated security analysis using multiple SAST tools and secret detection.

🔗 **[Complete documentation](./docs/appsec.md)**

## 2. Deploy Docker Applications with .env file from GitHub Secrets/Vars 🚀
Deploy a docker applications including `.env` file from a list of environment variable names and GitHub Secrets/Variables.

🔗 **[Complete documentation](./docs/build-deploy-docker-app-with-env.md)**

## 3. Deploy Kubernetes Secrets from GitHub Secrets/Vars 🔐
Build and deploy Kubernetes Secrets from GitHub Secrets/Variables using `.env-secrets` file.

🔗 **[Complete documentation](./docs/build-deploy-k8s-secrets-with-env.md)**

---

## Scripts 🔧

Utility scripts for managing GitHub Secrets and Variables locally.

### 1. Clone Environment Secrets
Clone all secrets and variables from one environment to another.

🔗 **[Documentation](./docs/scripts-clone-environment-secrets.md)**

### 2. Compare Environment Entries
Compare `.env-secrets` file with GitHub environment to identify missing entries.

🔗 **[Documentation](./docs/scripts-compare-env-entries.md)**

### 3. Create Environment Secrets
Bulk create secrets or variables from a `.env` file.

🔗 **[Documentation](./docs/scripts-create-environment-secrets.md)**

---

## Development Standards

We recommend using the **KISS** principle (*Keep It Simple*) for easy reading and maintenance of *Actions*.

### Here are some standards used for Actions:
- **Simple workflow** - Do **one thing only** and **do it well**.
- **Abstraction** - Should be abstract, generic, flexible and reusable, with no project specific details.
- **Descriptive Steps and Jobs** - **Short names** in English (*name: Create Manual*).

> Always use *ENGLISH*.

> Any *Project Specific* action should not be published here.
