# Harbor Configuration Reconciliation

## Overview

This repository implements GitOps-managed Harbor configuration using a **CronJob-based reconciliation pattern**. Instead of managing Harbor state through the UI or Helm values alone, desired configuration is declared in YAML and automatically applied to Harbor via its REST API v2.0.

### Why This Approach?

- **Declarative**: Harbor configuration lives in Git alongside infrastructure
- **Auditable**: All changes tracked via Git history and PRs
- **Idempotent**: Safe to re-run, only applies actual differences
- **Immediate**: Changes apply on next CronJob cycle (every 15 minutes max)
- **No rebuilds**: Unlike Helm values which require chart upgrades

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Git Repository                          │
│  ┌──────────────────┐  ┌──────────────────────────────┐    │
│  │ harbor-config.yaml│  │ scripts/reconcile_harbor.py │    │
│  │ (ConfigMap)      │  │ (script source file)        │    │
│  └────────┬─────────┘  └──────────────┬───────────────┘    │
│           │                           │                     │
│           │         ┌─────────────────▼────────────┐       │
│           │         │  Kustomize configMapGenerator│       │
│           │         │  (auto-generates ConfigMap)  │       │
│           │         └──────────────┬────────────────┘       │
└───────────┼────────────────────────┼───────────────────────┘
            │                        │
            ▼                        ▼
    ┌─────────────────┐      ┌──────────────────┐
    │   FluxCD        │      │  CronJob runs    │
    │ syncs to cluster│  →   │ every 15 minutes │
    └─────────────────┘      │ (namespace:harbor)│
                             └────────┬─────────┘
                                      │
                                      ▼
                             ┌──────────────────┐
                             │ Python Script    │
                             │ reads ConfigMap  │
                             │ calls Harbor API │
                             └────────┬─────────┘
                                      │
                                      ▼
                             ┌──────────────────┐
                             │   Harbor Core    │
                             │  (API v2.0)      │
                             │                  │
                             │ - System Config  │
                             │ - Projects       │
                             │ - Robot Accounts │
                             │ - Webhooks       │
                             └──────────────────┘
```

## Files

| File | Description |
|------|-------------|
| `apps/harbor/harbor-config.yaml` | ConfigMap containing desired Harbor state |
| `apps/harbor/harbor-reconciler-rbac.yaml` | ServiceAccount + Role + RoleBinding for CronJob |
| `apps/harbor/harbor-reconciler-cronjob.yaml` | CronJob definition |
| `apps/harbor/scripts/reconcile_harbor.py` | Python reconciliation script source |
| `apps/harbor/kustomization.yaml` | Kustomize config with `configMapGenerator` for script |

## Configuration Schema

The `harbor-config.yaml` ConfigMap contains a YAML document with the following structure:

### System Settings

Applies global Harbor configuration via `PUT /api/v2.0/configurations`:

```yaml
system_settings:
  auth_mode: "db_auth"                    # db_auth, ldap_auth, oidc_auth
  token_expiration: 7200                  # seconds (default: 7200 = 2h)
  project_creation_restriction: "everyone"  # everyone or adminonly
  registry_update_interval: 168           # hours for vulnerability scan updates
  ssl_verify_cert: true                   # verify SSL on outbound connections
  max_upload_size: "0"                    # MB (0 = unlimited)
```

Reference: [Harbor Configuration Items](https://goharbor.io/docs/main/install-config/configure-system-settings-cli)

### Projects

Creates and updates projects via `POST /api/v2.0/projects`:

```yaml
projects:
  - name: "production"
    public: false                    # Private project (true = public)
    prevent_vuln: true              # Prevent vulnerable images from running
    scan_on_push: true              # Auto-scan images on push
    vulnerability_threshold: "high"  # negligible, low, medium, high, critical
    content_trust: true             # Require signed images (noted, API limited)

  - name: "library"
    public: true
    prevent_vuln: false
    scan_on_push: true
    vulnerability_threshold: "negligible"
```

**Behavior:**
- Missing projects are created
- Existing projects have properties updated where possible
- Projects not in config are left untouched (not deleted)

### Robot Accounts

Creates robot accounts per project via `POST /api/v2.0/projects/{name}/robots`:

```yaml
robot_accounts:
  - project: "production"
    name: "ci-deploy-bot"
    description: "CI/CD deployment robot"
    duration: 720                     # hours (default: 768 = 32 days)
    permissions:
      - resource: "production"
        access: "push,pull,delete"   # comma-separated: admin, push, pull, delete
        type: "project"

  - project: "development"
    name: "dev-build-bot"
    description: "Developer build access"
    duration: 720
    permissions:
      - resource: "development"
        access: "push,pull"
        type: "project"
```

**Notes:**
- Robot accounts have expiration; set `duration` to renew before expiry
- Existing robots with same name are not modified
- Robot secrets (credentials) must be retrieved from Harbor UI/API after creation

### Webhooks

Configures notification endpoints via `POST /api/v2.0/projects/{name}/webhooks`:

```yaml
webhooks:
  - project: "production"
    name: "build-notification"
    url: "https://webhook.internal/harbor/production"
    events:
      - "push"      # Image pushed
      - "delete"    # Image deleted
      - "scan"      # Scan completed (optional)

  - project: "staging"
    name: "deployment-trigger"
    url: "https://ci.internal/webhook/staging"
    events:
      - "push"
```

## Usage

### Updating Harbor Configuration

1. **Edit** `apps/harbor/harbor-config.yaml` with desired changes
2. **Commit and push** to the repository
3. **FluxCD syncs** the change within 10 minutes (configured in `cluster/apps.yaml`)
4. **CronJob reconciles** Harbor state every 15 minutes

### Manual Trigger

To run reconciliation immediately:

```bash
# Delete the last Job to trigger a new CronJob run
kubectl delete job -n harbor -l 'job-name=harbor-reconciler'

# Or create a one-time Job
kubectl create job -n harbor --from=cronjob/harbor-reconciler manual-reconcile
```

### Viewing Logs

```bash
# Recent reconciliation logs
kubectl get jobs -n harbor -l 'job-name=harbor-reconciler' -o name | xargs kubectl logs

# Latest successful job
LATEST=$(kubectl get jobs -n harbor -l 'job-name=harbor-reconciler' --sort-by='.metadata.creationTimestamp' | tail -1 | cut -d' ' -f1)
kubectl logs -n harbor "$LATEST"
```

### Debugging

```bash
# Check if ConfigMap is synced
kubectl get configmap harbor-config -n harbor -o yaml

# Verify environment variables in CronJob
kubectl get cronjob harbor-reconciler -n harbor -o yaml | grep -A 20 "env:"

# Test connectivity from within the namespace
kubectl run test-harbor --rm -it --restart=Never --image=python:3.12-slim \
  -n harbor -- bash
```

## Security Considerations

### Admin Credentials

The CronJob uses the Harbor admin account from `harbor-admin-secret`:
- **Existing secret**: Uses same credentials as Helm chart
- **Rotation**: Update `harbor-admin-secret.yaml` (SOPS encrypted) and commit
- **Least privilege**: Script only performs configured actions

### TLS Configuration

By default, TLS verification is enabled (`HARBOR_VERIFY_TLS=true`). If Harbor uses self-signed certificates:

1. Set `HARBOR_VERIFY_TLS: "false"` in the CronJob
2. **Better option**: Configure cert-manager to issue certs for `harbor-core.harbor.svc.cluster.local`

### Network Security

- CronJob runs **inside cluster**, communicates with `harbor-core.harbor.svc.cluster.local`
- No external network exposure
- Consider NetworkPolicy if your cluster enforces one

## Limitations & Known Issues

1. **Project updates are limited**: Some project properties cannot be updated via API after creation (e.g., some security settings require artifact-level policies)

2. **Robot account deletion not implemented**: Existing robots not in config persist (safe default). Add manual cleanup if needed.

3. **No webhook updates**: Webhooks with same name are not modified, only created if missing.

4. **Depends on Harbor availability**: If Harbor is down during reconciliation, Job fails and retries next cycle.

5. **SOPS encryption**: Current `harbor-config.yaml` is unencrypted as it contains no secrets. Add sensitive values (LDAP passwords) and encrypt with SOPS if needed.

## Extending the Script

### Adding New Features

1. **Add API methods** to `HarborClient` class in `scripts/reconcile_harbor.py`:
   ```python
   def list_replication_policies(self):
       return self._request('GET', '/api/v2.0/replications')
   ```

2. **Add config section** to the schema in `harbor-config.yaml`

3. **Implement reconciliation logic** in `main()`:
   ```python
   replicate_configs = config.get('replications', [])
   reconcile_replications(client, replicate_configs)
   ```

4. **Update documentation** in this file

### Available Harbor API Endpoints

- Health: `GET /api/v2.0/health`
- Configurations: `GET/PUT /api/v2.0/configurations`
- Projects: `GET/POST/PUT/DELETE /api/v2.0/projects/*`
- Robot accounts: `GET/POST/DELETE /api/v2.0/robots`, `/api/v2.0/projects/{id}/robots`
- Webhooks: `GET/POST/PUT/DELETE /api/v2.0/projects/{id}/webhooks`
- Replications: `GET/POST/PUT/DELETE /api/v2.0/replications`
- Users: `GET/POST/PUT/DELETE /api/v2.0/users` (admin only)

Full API documentation: [Harbor Swagger](https://demo.goharbor.io/devcenter-api-2.0)

## Troubleshooting

### CronJob Not Running

```bash
# Check CronJob status
kubectl get cronjob harbor-reconciler -n harbor

# Check last scheduled job
kubectl get jobs -n harbor --field-selector metadata.name=harbor-reconciler-*

# View events
kubectl get events -n harbor --sort-by='.lastTimestamp' | grep harbor-reconciler
```

### Reconciliation Fails

```bash
# Check logs for errors
kubectl logs -n harbor $(kubectl get jobs -n harbor -l 'job-name=harbor-reconciler' -o jsonpath='{.items[-1:].metadata.name}')

# Common issues:
# - Connection refused: Harbor Core not available, check Helm release
# - 401 Unauthorized: Admin credentials incorrect in secret
# - 403 Forbidden: Account doesn't have admin role
```

### Harbor API Rate Limiting

If running too frequently, Harbor may throttle requests:

- Current schedule: every 15 minutes
- `concurrencyPolicy: Forbid` prevents overlapping runs
- Increase interval if needed: edit CronJob `schedule:` field

## References

- [Harbor Configuration Documentation](https://goharbor.io/docs/main/install-config/configure-system-settings-cli)
- [Harbor API v2.0 Swagger](https://demo.goharbor.io/devcenter-api-2.0)
- [FluxCD HelmRelease Docs](https://fluxcd.io/flux/components/helm/helmreleases/)
- [Kubernetes CronJob Docs](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/)
