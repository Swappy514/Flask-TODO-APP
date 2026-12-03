# Network and app troubleshooting learning

## Incident: the app endpoint was unreachable after VM provisioning

After deploying the VM, requests to `http://172.198.75.239:8080/health` could not connect. Azure reported the VM as running, so the initial symptom looked like a network or NSG problem.

### Diagnosis

The VM state and cloud-init logs narrowed it down to app startup rather than the NSG:

```powershell
az vm get-instance-view -g aznetlab-rg -n aznetlab-vm

az vm run-command invoke -g aznetlab-rg -n aznetlab-vm `
  --command-id RunShellScript `
  --scripts "systemctl status taskapp --no-pager -l; cloud-init status --long; tail -n 40 /var/log/cloud-init-output.log"
```

The VM was running, but `taskapp.service` did not exist. `cloud-init status --long` reported invalid YAML at the embedded `app.py` content, beginning with `import os`. The NSG already allowed TCP port `8080`; it was not the cause.

### Root cause and fix

In [`infra/terraform/cloud-init.yaml.tftpl`](./infra/terraform/cloud-init.yaml.tftpl), the first line of the YAML block-scalar content was indented too little. Cloud-init rejected the file, so it never wrote the app or systemd service. I corrected the indentation, rendered the template, parsed the result as YAML, and replaced the VM. The health endpoint then returned:

```json
{"status":"healthy"}
```

The remote task API was subsequently tested through create, list, update, and delete.

### What this incident does not demonstrate

This was a real app-reachability incident, but **not** an NSG-rule or Load Balancer health-probe failure. The deployed Free-account version has one VM and no Load Balancer, health probe, or DNS zone. The target two-VM architecture is diagrammed in the [README](./README.md); evidence of DNS resolution and an HTTP response through a Load Balancer still requires deploying that higher-cost architecture and collecting fresh output.
