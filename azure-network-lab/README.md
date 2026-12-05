# Azure Hub-and-Spoke Network Lab

This lab adds a cost-conscious Azure network foundation to the Flask TODO app.
The default deployment is not public and creates no Load Balancer, public IP
address, DNS zone, NAT Gateway, or Bastion. Public hosting is an explicit
opt-in and may consume Azure credits or incur charges.

## What is provisioned

- One resource group, hub VNet, spoke VNet, and subnets. VNets, subnets, and
  NSGs have no direct hourly charge. VNet peering is disabled by default
  because cross-VNet data transfer can be charged.
- A hub NSG and a spoke app NSG. The app NSG is created by the ARM template and
  associated with the app subnet by Terraform. It permits TCP/5000 only from
  the `VirtualNetwork` service tag and denies all other inbound traffic.
- An optional single Ubuntu B1ms VM with the Flask app installed by cloud-init.
  It is disabled by default. Enable it only after confirming the VM and disk
  are covered by your remaining credits or free-service allowance in your
  chosen region. VM and disk charges may apply.
- Optional public HTTPS hosting through a Standard public IP with a unique
  `cloudapp.azure.com` DNS label and a Let's Encrypt certificate. The VM's
  SSH port is not exposed. The public IP and VM can incur charges.

For a no-charge app test, run the app locally. A single private app VM does not
provide high availability and may incur compute and disk charges. VNet peering
does not provide transitive routing or make the hub a router; an NVA, VPN
gateway, or firewall would add chargeable resources and is outside this lab.

## Current live demo

The Flask app is available at
[https://flasktodo-ae0366ebd2.azurewebsites.net/](https://flasktodo-ae0366ebd2.azurewebsites.net/).
It is hosted separately on Azure Functions Consumption and is not connected to
the hub-and-spoke VNets or a Load Balancer in this lab. The Functions plan,
storage, and monitoring may consume Azure credits or incur charges; this is
not guaranteed to remain free. HTTPS-only access and TLS 1.2 are enabled.

## Prerequisites

- Azure CLI, Terraform 1.5+, and an Azure subscription.
- Azure CLI authenticated with `az login`, and a selected subscription:

  ```bash
  az account set --subscription "<subscription-id>"
  ```

- For the optional VM, an SSH public key and confirmation that the VM and disk
  fit within your remaining free allowance.

## Configure and validate

Run commands from the repository root:

```bash
cd azure-network-lab/terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -check
terraform validate
terraform plan
```

GitHub Actions runs these validations when changes are pushed to this lab or
opened in a pull request; it validates the files but does not deploy Azure
resources.

By default, the plan contains only the network foundation and NSGs; the VNets
are not connected to each other. To create VNet peerings, set
`enable_vnet_peering = true`; cross-VNet data transfer can then incur charges.
To run the app publicly, set `enable_app_vm = true`,
`enable_public_web = true`, and provide `admin_ssh_public_key` plus a globally
unique `public_dns_label` in `terraform.tfvars`. This creates a VM and public
IP that may consume credits or incur charges. It exposes HTTPS and HTTP
(redirected to HTTPS), not SSH.

Review the plan carefully and check current Azure pricing and your free-account
quotas and credit balance before applying. Creating the VM and public IP may
incur charges. Enabling VNet peering can incur data-transfer charges.

```bash
terraform apply
```

The VM does not have a public SSH endpoint. To verify the app from Azure, use
the Azure VM Run Command extension:

```bash
az vm run-command invoke \
  --resource-group flask-network-lab-rg \
  --name flask-network-lab-app \
  --command-id RunShellScript \
  --scripts "curl --fail --silent http://127.0.0.1:5000/ >/dev/null"
```

The VM name and resource group are configurable; use the corresponding values
from `terraform.tfvars`.

## Troubleshooting

The scripts under `scripts/` check both peering states and, when a VM is
provided, run a local HTTP health check inside it. They require Azure CLI login
and an existing deployment.

```bash
# Bash
bash ./azure-network-lab/scripts/verify-network.sh flask-network-lab-rg

# PowerShell
./azure-network-lab/scripts/verify-network.ps1 -ResourceGroup flask-network-lab-rg
```

Supply a VM name as the second Bash argument or with `-VmName` to check the app
too.

## Cleanup

Destroy the resources from the Terraform directory when finished:

```bash
terraform destroy
```

Confirm the plan targets only this lab before approving destruction. Delete
the Terraform state and local `terraform.tfvars` only when you no longer need
them; neither should be committed.
