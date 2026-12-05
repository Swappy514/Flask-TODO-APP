resource "azurerm_public_ip" "app" {
  count               = var.enable_public_web ? 1 : 0
  name                = "${var.name_prefix}-app-ip"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = var.public_dns_label
}

resource "azurerm_network_interface" "app" {
  count               = var.enable_app_vm ? 1 : 0
  name                = "${var.name_prefix}-app-nic"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.app.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = var.enable_public_web ? azurerm_public_ip.app[0].id : null
  }
}

resource "azurerm_linux_virtual_machine" "app" {
  count               = var.enable_app_vm ? 1 : 0
  name                = "${var.name_prefix}-app-vm"
  computer_name       = "flask-app"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  size                = "Standard_B1ms"
  admin_username      = var.admin_username

  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.app[0].id]
  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    app_repo_url = var.app_repo_url
    app_fqdn     = var.enable_public_web ? azurerm_public_ip.app[0].fqdn : "_"
  }))

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.admin_ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
}
