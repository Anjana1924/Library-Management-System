variable "project_name" {
  description = "Project name used for Azure resources"
  type        = string
  default     = "library-management"
}

variable "location" {
  description = "Azure deployment region"
  type        = string
  default     = "centralindia"
}

variable "vm_size" {
  description = "Azure Linux VM size"
  type        = string
  default     = "Standard_B2s_v2"
}

variable "admin_username" {
  description = "Linux VM administrator username"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "SSH public key for Azure VM authentication"
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "Public IP CIDR allowed to access SSH"
  type        = string
}
