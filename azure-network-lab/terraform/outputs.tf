output "resource_group_name" {
  description = "Resource group containing the lab."
  value       = azurerm_resource_group.lab.name
}

output "hub_vnet_name" {
  description = "Name of the hub virtual network."
  value       = azurerm_virtual_network.hub.name
}

output "spoke_vnet_name" {
  description = "Name of the spoke virtual network."
  value       = azurerm_virtual_network.spoke.name
}

output "app_vm_private_ip" {
  description = "Private IP of the optional app VM; null when it is disabled."
  value       = var.enable_app_vm ? azurerm_network_interface.app[0].private_ip_address : null
}

output "app_public_url" {
  description = "HTTPS URL of the optional public Flask app; null when public hosting is disabled."
  value       = var.enable_public_web ? "https://${azurerm_public_ip.app[0].fqdn}" : null
}
