variable "name_prefix" {
  description = "Lowercase resource-name prefix, 3-15 characters."
  type        = string
  default     = "aznetlab"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,14}$", var.name_prefix))
    error_message = "name_prefix must start with a lowercase letter and contain only lowercase letters, digits, or hyphens (3-15 characters)."
  }
}

variable "location" {
  description = "Azure region for the lab."
  type        = string
  default     = "India South Central"
}

variable "vm_size" {
  description = "Azure VM size. Standard_B1s may qualify for the Azure free VM allowance in eligible subscriptions and regions; verify current offer terms."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  description = "Linux VM administrator name."
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "OpenSSH public key installed on the backend VMs."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^(ssh-rsa|ssh-ed25519|ecdsa-sha2-nistp(256|384|521)) ", var.ssh_public_key))
    error_message = "ssh_public_key must be a valid OpenSSH public key."
  }
}

variable "admin_ssh_cidr" {
  description = "Optional trusted IPv4 CIDR allowed to SSH to backend VMs. Leave empty to disable SSH ingress."
  type        = string
  default     = ""

  validation {
    condition     = var.admin_ssh_cidr == "" || (can(cidrhost(var.admin_ssh_cidr, 0)) && var.admin_ssh_cidr != "0.0.0.0/0")
    error_message = "admin_ssh_cidr must be empty or a valid CIDR other than 0.0.0.0/0."
  }
}

variable "dns_zone_name" {
  description = "Optional public DNS zone to create (for a domain you control). Leave empty to use the VM public IP."
  type        = string
  default     = ""
}

variable "dns_record_name" {
  description = "Host label for the public DNS A record when dns_zone_name is set."
  type        = string
  default     = "app"
}

variable "tags" {
  description = "Tags applied to lab resources."
  type        = map(string)
  default = {
    environment = "lab"
    managed_by  = "terraform"
  }
}
