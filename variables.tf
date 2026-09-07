variable "tenancy_ocid" {
  type = string
}

variable "compartment_ocid" {
  description = "OCID of the compartment where all resources are created. Can be the tenancy OCID."
  type        = string
}

variable "region" {
  type    = string
  default = "eu-madrid-1"
}

variable "ssh_public_key" {
  type = string
}

variable "vm_display_name" {
  type    = string
  default = "my-oci-vm"
}

variable "vm_shape" {
  description = "Always Free ARM shape. VM.Standard.A1.Flex is the only free ARM shape."
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "vm_ocpus" {
  description = "OCPUs for A1.Flex (1-4, 4 free total). 1 OCPU = 2 vCPUs."
  type        = number
  default     = 1
}

variable "vm_memory_gbs" {
  description = "RAM in GB for A1.Flex (24 GB free total)."
  type        = number
  default     = 6
}

variable "boot_volume_gbs" {
  description = "Boot volume size in GB (200 GB free total boot+block). 50 leaves room for 2 VMs."
  type        = number
  default     = 50
}

variable "availability_domain" {
  description = "Explicit AD (e.g. 'yNlJ:EU-MADRID-1-AD-1'). Null = first available AD."
  type        = string
  default     = null
}

variable "vcn_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "subnet_cidr" {
  type    = string
  default = "10.0.0.0/24"
}

variable "ssh_allowed_cidr" {
  type    = string
  default = "0.0.0.0/0"
}

variable "bucket_name" {
  description = "Nombre del bucket Standard (free 10GB). Debe ser unico en el namespace."
  type        = string
  default     = "my-oci-bucket"
}

variable "bucket_versioning" {
  type    = string
  default = "Disabled"
}

variable "billing_alert_email" {
  description = "Email que recibe las alertas de presupuesto (avisos de cobro). Defínela en el workspace de Terraform Cloud (no en el repo)."
  type        = string
}

variable "budget_limit_usd" {
  description = "Tope mensual del presupuesto OCI para disparar alertas. Valor bajO = avisa ante cualquier gasto."
  type        = number
  default     = 1
}

variable "duckdns_domain" {
  description = "Full DuckDNS domain (e.g. myapp.duckdns.org). Same value as DUCKDNS_DOMAIN in apps/caddy/.env. Empty disables the DuckDNS update."
  type        = string
  default     = ""

  validation {
    condition     = var.duckdns_domain == "" || endswith(var.duckdns_domain, ".duckdns.org")
    error_message = "duckdns_domain must be empty or end with .duckdns.org (e.g. myapp.duckdns.org)."
  }
}

variable "duckdns_token" {
  description = "DuckDNS API token. Set as a sensitive Terraform variable in the TFC workspace, never in the repo. Empty disables the DuckDNS update."
  type        = string
  default     = ""
  sensitive   = true
}
