variable "location" {
  description = "Azure region for the lab resources."
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Resource group for the lab resources."
  type        = string
  default     = "flask-network-lab-rg"
}

variable "name_prefix" {
  description = "Prefix used to name network resources."
  type        = string
  default     = "flask-lab"
}

variable "enable_app_vm" {
  description = "Create one private app VM. Check free-account eligibility first."
  type        = bool
  default     = false
}

variable "enable_vnet_peering" {
  description = "Create VNet peerings; traffic across them can incur data-transfer charges."
  type        = bool
  default     = false
}

variable "enable_public_web" {
  description = "Assign a public IP and allow HTTP/HTTPS ingress to the app VM."
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_public_web || var.enable_app_vm
    error_message = "Set enable_app_vm to true when enable_public_web is true."
  }
}

variable "public_dns_label" {
  description = "Globally unique Azure public IP DNS label used for the app hostname."
  type        = string
  default     = ""

  validation {
    condition     = !var.enable_public_web || length(trimspace(var.public_dns_label)) >= 3
    error_message = "Set a unique public_dns_label of at least 3 characters when enable_public_web is true."
  }
}

variable "admin_username" {
  description = "Linux VM administrator name, used only when enable_app_vm is true."
  type        = string
  default     = "azureuser"
}

variable "admin_ssh_public_key" {
  description = "SSH public key for the optional VM; no SSH ingress rule is created."
  type        = string
  default     = ""

  validation {
    condition     = !var.enable_app_vm || length(trimspace(var.admin_ssh_public_key)) > 0
    error_message = "Set admin_ssh_public_key when enable_app_vm is true."
  }
}

variable "app_repo_url" {
  description = "Git URL cloned by cloud-init when creating the optional app VM."
  type        = string
  default     = "https://github.com/devulapallishalini/Flask-TODO-APP.git"
}
