variable "prefix" {
  type        = string
  default     = "prestashop"
  description = "Naming prefix for Azure resources"
}

variable "location" {
  type        = string
  default     = "centralus"
  description = "Azure region"
}

variable "admin_username" {
  type        = string
  default     = "nnadozie"
  description = "SSH username for the Ubuntu VM"
}

variable "ssh_public_key_path" {
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
  description = "Path to SSH public key"
}

variable "admin_ssh_cidr" {
  type        = string
  description = "Your IP in CIDR format (e.g., 203.0.113.10/32) allowed for SSH"
}

variable "dns_label" {
  type        = string
  description = "Globally unique DNS label per region for <label>.<region>.cloudapp.azure.com"
}

variable "vm_size" {
  type        = string
  default     = "Standard_B2ats_v2"
}

variable "mysql_admin_user" {
  type        = string
  default     = "nnadozie"
}

variable "mysql_admin_password" {
  type        = string
  sensitive   = true
  description = "Strong password for MySQL Flexible Server"
}

variable "mysql_sku_name" {
  type        = string
  default     = "B_Standard_B1ms"
}

variable "mysql_version" {
  type        = string
  default     = "8.0.21"
}

variable "tags" {
  type = map(string)
  default = {
    project    = "prestashop-interview"
    managed-by = "terraform"
  }
}