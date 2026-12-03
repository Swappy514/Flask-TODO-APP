terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

resource "azurerm_resource_group" "lab" {
  name     = "${var.name_prefix}-rg"
  location = var.location
  tags     = var.tags
}

resource "random_string" "storage_suffix" {
  length  = 8
  lower   = true
  upper   = false
  numeric = true
  special = false
}

locals {
  storage_account_name = "${substr(replace(var.name_prefix, "-", ""), 0, 12)}${random_string.storage_suffix.result}"
}

resource "azurerm_resource_group_template_deployment" "companion_storage" {
  name                = "${var.name_prefix}-diagnostics"
  resource_group_name = azurerm_resource_group.lab.name
  deployment_mode     = "Incremental"
  template_content    = file("${path.module}/../arm/storage-account.json")

  lifecycle {
    replace_triggered_by = [azurerm_resource_group.lab.id]
  }

  parameters_content = jsonencode({
    storageAccountName = { value = local.storage_account_name }
    location           = { value = azurerm_resource_group.lab.location }
    tags               = { value = var.tags }
  })
}
