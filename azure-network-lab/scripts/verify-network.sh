#!/usr/bin/env bash
set -euo pipefail

resource_group="${1:-flask-network-lab-rg}"
vm_name="${2:-}"
name_prefix="${3:-flask-lab}"
hub_vnet="${name_prefix}-hub-vnet"
spoke_vnet="${name_prefix}-spoke-vnet"

if ! command -v az >/dev/null 2>&1; then
  echo "Azure CLI (az) is required." >&2
  exit 1
fi

az account show --query id --output tsv >/dev/null

for spec in "${hub_vnet}:hub-to-spoke" "${spoke_vnet}:spoke-to-hub"; do
  vnet="${spec%%:*}"
  peering="${spec#*:}"
  state="$(az network vnet peering show \
    --resource-group "$resource_group" \
    --vnet-name "$vnet" \
    --name "$peering" \
    --query peeringState \
    --output tsv)"
  if [[ "$state" != "Connected" ]]; then
    echo "Peering $vnet/$peering is '$state', expected 'Connected'." >&2
    exit 1
  fi
  echo "OK: $vnet/$peering is Connected"
done

nsg_id="$(az network vnet subnet show \
  --resource-group "$resource_group" \
  --vnet-name "$spoke_vnet" \
  --name app-subnet \
  --query networkSecurityGroup.id \
  --output tsv)"
if [[ -z "$nsg_id" || "$nsg_id" == "None" ]]; then
  echo "The spoke app subnet has no associated NSG." >&2
  exit 1
fi
echo "OK: app-subnet has NSG $nsg_id"

if [[ -n "$vm_name" ]]; then
  az vm run-command invoke \
    --resource-group "$resource_group" \
    --name "$vm_name" \
    --command-id RunShellScript \
    --scripts "curl --fail --silent http://127.0.0.1:5000/ >/dev/null"
  echo "OK: Flask app returned a successful local HTTP response"
fi
