resource "azurerm_public_ip" "app" {
  name                = "${var.name_prefix}-app-pip"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_dns_zone" "app" {
  count               = var.dns_zone_name == "" ? 0 : 1
  name                = var.dns_zone_name
  resource_group_name = azurerm_resource_group.lab.name
  tags                = var.tags
}

resource "azurerm_dns_a_record" "app" {
  count               = var.dns_zone_name == "" ? 0 : 1
  name                = var.dns_record_name
  zone_name           = azurerm_dns_zone.app[0].name
  resource_group_name = azurerm_resource_group.lab.name
  ttl                 = 300
  records             = [azurerm_public_ip.app.ip_address]
  tags                = var.tags
}

resource "azurerm_network_interface" "app" {
  name                = "${var.name_prefix}-vm-nic"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = var.tags

  ip_configuration {
    name                          = "app"
    subnet_id                     = azurerm_subnet.app.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.app.id
    primary                       = true
  }
}

resource "azurerm_linux_virtual_machine" "app" {
  name                            = "${var.name_prefix}-vm"
  computer_name                   = "${var.name_prefix}-vm"
  location                        = azurerm_resource_group.lab.location
  resource_group_name             = azurerm_resource_group.lab.name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.app.id]
  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    app_source       = file("${path.module}/../../azure_lab/app.py")
    requirements_txt = file("${path.module}/../../azure_lab/requirements.txt")
  }))
  tags = var.tags

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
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

  boot_diagnostics {
    storage_account_uri = "https://${local.storage_account_name}.blob.core.windows.net/"
  }

  depends_on = [
    azurerm_resource_group_template_deployment.companion_storage,
    azurerm_subnet_network_security_group_association.app,
  ]
}
