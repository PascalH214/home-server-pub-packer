variable "pm_api_endpoint" {
}

variable "pm_id" {
  default = 999
}

variable "pm_username" {
  default = "root@pam!packer"
  sensitive = true
}

variable "pm_token" {
  sensitive = true
}

variable "pm_node" {
  default = "pve"
}

variable "pm_iso_file" {
  default = "local:iso/ubuntu-server-24.04.03.iso"
}
