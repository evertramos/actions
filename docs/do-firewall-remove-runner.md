# DigitalOcean Firewall - Remove Runner IP

Action that removes the inbound TCP rule previously added for the GitHub Actions runner IP from a DigitalOcean firewall, and cleans up SSH files from the runner.

This is the cleanup counterpart of [do-firewall-add-runner](do-firewall-add-runner.md) and should always run at the end of your workflow with `if: always()`.

## How to Use

### Inputs

| Input | Required | Default | Description |
|---|---|---|---|
| `do-token` | yes | — | DigitalOcean API token |
| `firewall-id` | yes | — | Firewall ID (use output from `do-firewall-add-runner`) |
| `runner-ip` | yes | — | Runner IP to remove (use output from `do-firewall-add-runner`) |
| `port` | no | `22` | TCP port that was opened for the runner IP |

### Minimal example

```yaml
- name: Remove runner IP from firewall
  if: always()
  uses: engagementlabs/actions/.github/actions/do-firewall-remove-runner@main
  with:
    do-token: ${{ secrets.DIGITALOCEAN_ACCESS_TOKEN }}
    firewall-id: ${{ steps.open-firewall.outputs.firewall-id }}
    runner-ip: ${{ steps.open-firewall.outputs.runner-ip }}
```

> **⚠️ [IMPORTANT]** The `if: always()` is required so the rule is removed even if previous steps fail. Without it, a failed deploy will leave the runner IP permanently open in the firewall.

## What this action does

1. Installs and authenticates `doctl` via `digitalocean/action-doctl@v2`
2. Removes the inbound TCP rule `runner-ip/32 → port` from the firewall
3. Removes `~/.ssh/id_rsa` and `~/.ssh/known_hosts` from the runner

If `runner-ip` or `firewall-id` are empty (e.g. the add step never ran), the firewall step is skipped with a warning instead of failing the pipeline.

## Complete workflow example

See [do-firewall-add-runner.md](do-firewall-add-runner.md#complete-workflow-example) for a full workflow using both actions together.
