output "resource_group_name" {
  description = "Resource group containing the lab."
  value       = azurerm_resource_group.lab.name
}

output "app_public_ip" {
  description = "Static public IP of the app VM."
  value       = azurerm_public_ip.app.ip_address
}

output "app_url" {
  description = "HTTP URL for the app, using the public DNS record if configured."
  value       = var.dns_zone_name == "" ? "http://${azurerm_public_ip.app.ip_address}:8080" : "http://${azurerm_dns_a_record.app[0].fqdn}:8080"
}

output "dns_zone_name_servers" {
  description = "Name servers to delegate at your domain registrar when a public DNS zone is configured."
  value       = var.dns_zone_name == "" ? [] : azurerm_dns_zone.app[0].name_servers
}

output "app_vm_private_ip" {
  description = "Private IP address of the Flask VM."
  value       = azurerm_network_interface.app.private_ip_address
}
