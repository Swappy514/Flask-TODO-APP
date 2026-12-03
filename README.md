# Hub-and-spoke Azure network lab

This fork retains its original full-stack Flask TODO application in `app/` and adds a separate Azure networking lab. Terraform deploys the small JSON task API in `azure_lab/`; it does not replace or deploy the original app.

The lab builds a lower-cost Azure network with Terraform, uses an ARM template for its diagnostics storage account, and deploys the task API to one Linux VM.

## Repository components

- `app/` and `run.py` retain the original full-stack TODO application, including authentication, task pages, and profile pages.
- `azure_lab/` is the lightweight JSON API used by this network lab. The VM runs this API, not the original full-stack application.
- `infra/`, `scripts/`, and `tests/` contain Azure provisioning, endpoint checks, and lab API tests.

The default Azure region is **India South Central**, selected after the subscription reported B1s unavailable in East US. B1s capacity can still change and is not guaranteed.

## Architecture

- **Hub VNet (`10.0.0.0/16`)** has a shared-services subnet. **Spoke VNet (`10.1.0.0/16`)** has the app subnet; bidirectional VNet peering connects them.
- One Ubuntu VM runs the Flask API on port `8080` and has a public IP. The NSG allows public HTTP access to the app; SSH remains disabled unless you explicitly supply a trusted source CIDR.
- The VM public IP also provides outbound connectivity for cloud-init package installation, avoiding a separate NAT Gateway.
- An ARM deployment creates a StorageV2 account used for VM boot diagnostics. Terraform creates the network, compute, and optional DNS resources.
- If `dns_zone_name` is set, Terraform creates a public DNS zone and an `app` A record. You must delegate the zone's output name servers at your domain registrar before that hostname resolves publicly. Without a domain, the VM public IP is the app endpoint.

This reduced-cost option deliberately omits the Load Balancer, the second VM, and NAT Gateway; it therefore does not exercise load balancing or high availability. The hub is ready to host shared connectivity components, but this lab does not deploy an Azure Firewall or NVA. VNet peering alone does not force spoke traffic through a hub appliance.

### Full target architecture

The following diagram shows the requested two-VM Load Balancer/DNS design. It is the target architecture, **not the resources currently deployed**:

```mermaid
flowchart LR
    client([Client])
    dns[Azure Public DNS<br/>app.example.com]
    lb[Standard Azure Load Balancer<br/>Public frontend :80]
    pool[Backend pool<br/>TCP :8080]
    probe[HTTP health probe<br/>GET /health :8080]

    client -->|DNS lookup| dns
    dns -->|A record to LB public IP| lb
    client -->|HTTP :80| lb
    lb --> pool
    lb -. probes .-> probe

    subgraph Hub["Hub VNet 10.0.0.0/16"]
        shared["Shared-services subnet"]
    end

    subgraph Spoke["Spoke VNet 10.1.0.0/16"]
        subgraph AppSubnet["App subnet + NSG"]
            vm1["Backend VM 1<br/>Flask :8080"]
            vm2["Backend VM 2<br/>Flask :8080"]
        end
    end

    Hub <-->|VNet peering| Spoke
    pool --> vm1
    pool --> vm2
    probe -. checks .-> vm1
    probe -. checks .-> vm2
```

### Currently deployed topology and verification

The live lab currently has one VM with a direct public IP. It has no Azure DNS zone or Load Balancer, so the endpoint below is **not** DNS- or Load-Balancer-backed:

```text
GET http://172.198.75.239:8080/health
{"status":"healthy"}
```

The API was also smoke-tested by creating, listing, updating, and deleting a task. No DNS-resolution/HTTP-through-Load-Balancer screenshot is available from this deployment. See [LEARNING.md](./LEARNING.md) for the real startup/reachability incident and its diagnosis.

## Prerequisites

- An Azure subscription with permission to create resource groups, VNets, public IPs, VMs, DNS zones (optional), and storage accounts.
- Terraform 1.6 or newer, Azure CLI, and an SSH key pair.
- Set `ARM_SUBSCRIPTION_ID` to your subscription ID. Authenticate with `az login` before running Terraform.

PowerShell example:

```powershell
az login --scope https://graph.microsoft.com/.default
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)
```

Select your intended subscription with `az account set --subscription "<subscription-name-or-id>"` if you have more than one. The dedicated lab SSH key is `~/.ssh/aznetlab_ed25519`; keep its private half out of source control and share only the `.pub` file with Azure.

## Deploy

Run the following from the repository root in PowerShell:

```powershell
terraform -chdir=infra/terraform init
$publicKey = (Get-Content "$HOME\.ssh\aznetlab_ed25519.pub" -Raw).Trim()
terraform -chdir=infra/terraform plan -var "ssh_public_key=$publicKey"
# Review the plan and your Azure Cost Management balance before applying.
terraform -chdir=infra/terraform apply -var "ssh_public_key=$publicKey"
```

To allow SSH for troubleshooting, pass your public IPv4 CIDR explicitly; do not use `0.0.0.0/0`:

```powershell
terraform -chdir=infra/terraform plan `
  -var "ssh_public_key=$publicKey" `
  -var "admin_ssh_cidr=203.0.113.10/32"
```

Review the plan before applying. Replace the documentation-only `203.0.113.10/32` example with your actual public IPv4 CIDR if you enable SSH.

Optional DNS zone example:

```powershell
terraform -chdir=infra/terraform apply `
  -var "ssh_public_key=$publicKey" `
  -var "dns_zone_name=example.com" `
  -var "dns_record_name=app"
```

Replace `example.com` with a domain you control. The zone starts resolving publicly only after you update its registrar delegation to the name servers in `dns_zone_name_servers`.

Get the app URL and try the verification script:

```powershell
$url = terraform -chdir=infra/terraform output -raw app_url
.\scripts\verify-endpoint.ps1 -Endpoint $url
```

Or, from Bash:

```bash
terraform -chdir=infra/terraform output -raw app_url
./scripts/verify-endpoint.sh "$(terraform -chdir=infra/terraform output -raw app_url)"
```

The API supports `GET /tasks`, `POST /tasks` with `{"title":"..."}`, `PATCH /tasks/<id>` with `{"completed":true}`, and `DELETE /tasks/<id>`. Tasks are stored in the VM's memory and are lost on restart; a production app should use persistent storage.

## Network troubleshooting exercises

1. Run the endpoint verification script and compare the public IP with `terraform output`. DNS is not configured in the current deployment.
2. Inspect the VM's NIC and effective NSG rules to verify the app port is reachable and SSH is not open by default:

   ```powershell
   az network nic list --resource-group aznetlab-rg --query "[].name" --output tsv
   az network nic list-effective-nsg --resource-group aznetlab-rg --name aznetlab-vm-nic --output json
   ```

3. Check the VM boot diagnostics if cloud-init did not start the service; inspect the `taskapp.service` logs with Azure VM Run Command:

   ```powershell
   az vm run-command invoke --resource-group aznetlab-rg --name aznetlab-vm --command-id RunShellScript --scripts "systemctl status taskapp --no-pager; journalctl -u taskapp -n 50 --no-pager"
   ```

Update the example resource names if you changed `name_prefix`.

## CI

`.github/workflows/iac-validate.yml` checks Terraform formatting and validation, runs the Flask API unit tests, and parses the ARM template as JSON. It does not authenticate to Azure or deploy resources.

## Cost and cleanup

**Azure Free does not mean every resource in this project is free.** A B1s VM may qualify for a limited free allowance only when the subscription and region meet the current offer terms. The public IP, storage, OS disk, DNS zone (if enabled), network usage, and any VM time beyond the allowance may incur charges. This configuration avoids the separate NAT Gateway and Load Balancer, but it does not guarantee a zero bill. Check your subscription's Cost Management + Billing and current regional Azure prices before applying; set a budget alert if available. A budget alert warns you but does not stop resources or cap charges.

Delete the lab as soon as you finish:

```powershell
terraform -chdir=infra/terraform destroy -var "ssh_public_key=$publicKey"
```

Terraform's state contains infrastructure metadata; keep it private and do not commit local state files or secrets.
