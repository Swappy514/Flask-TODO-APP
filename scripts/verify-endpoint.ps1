param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $Endpoint
)

$ErrorActionPreference = "Stop"
$baseUrl = $Endpoint.TrimEnd("/")
if ($baseUrl -notmatch "^https?://") {
    $baseUrl = "http://$baseUrl"
}

$uri = [Uri]$baseUrl
Write-Host "Resolving $($uri.Host)..."
Resolve-DnsName -Name $uri.Host -ErrorAction Stop | Select-Object -First 1 Name,IPAddress

$port = if ($uri.IsDefaultPort) { 80 } else { $uri.Port }
Write-Host "Testing TCP connectivity to $($uri.Host):$port..."
Test-NetConnection -ComputerName $uri.Host -Port $port -InformationLevel Detailed

Write-Host "Checking health endpoint..."
Invoke-RestMethod -Uri "$baseUrl/health" -Method Get

Write-Host "Checking task API..."
Invoke-RestMethod -Uri "$baseUrl/tasks" -Method Get
