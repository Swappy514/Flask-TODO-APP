param(
    [string]$ResourceGroup = "flask-network-lab-rg",
    [string]$VmName = "",
    [string]$NamePrefix = "flask-lab"
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    throw "Azure CLI (az) is required."
}

az account show --query id --output tsv | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Azure CLI is not logged in. Run 'az login' and select a subscription."
}

$peerings = @(
    @{ Vnet = "$NamePrefix-hub-vnet"; Name = "hub-to-spoke" },
    @{ Vnet = "$NamePrefix-spoke-vnet"; Name = "spoke-to-hub" }
)

foreach ($peering in $peerings) {
    $state = az network vnet peering show `
        --resource-group $ResourceGroup `
        --vnet-name $peering.Vnet `
        --name $peering.Name `
        --query peeringState `
        --output tsv
    if ($LASTEXITCODE -ne 0) {
        throw "Could not read peering $($peering.Vnet)/$($peering.Name)."
    }
    if ($state -ne "Connected") {
        throw "Peering $($peering.Vnet)/$($peering.Name) is '$state', expected 'Connected'."
    }
    Write-Output "OK: $($peering.Vnet)/$($peering.Name) is Connected"
}

$nsgId = az network vnet subnet show `
    --resource-group $ResourceGroup `
    --vnet-name "$NamePrefix-spoke-vnet" `
    --name app-subnet `
    --query networkSecurityGroup.id `
    --output tsv
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($nsgId) -or $nsgId -eq "None") {
    throw "The spoke app subnet has no associated NSG."
}
Write-Output "OK: app-subnet has NSG $nsgId"

if ($VmName) {
    az vm run-command invoke `
        --resource-group $ResourceGroup `
        --name $VmName `
        --command-id RunShellScript `
        --scripts "curl --fail --silent http://127.0.0.1:5000/ >/dev/null"
    if ($LASTEXITCODE -ne 0) {
        throw "Flask app health check failed inside VM '$VmName'."
    }
    Write-Output "OK: Flask app returned a successful local HTTP response"
}
