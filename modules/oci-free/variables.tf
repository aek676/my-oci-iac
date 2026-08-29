variable "tenancy_ocid" {
  description = "OCID de la tenancy (root compartment)."
  type        = string
}

variable "compartment_ocid" {
  description = "OCID del compartment donde se crea todo. Puede ser el tenancy OCID."
  type        = string
}

variable "region" {
  description = "Region OCI, ej. eu-madrid-1."
  type        = string
}

variable "ssh_public_key" {
  description = "Clave publica SSH para opc (ed25519 o rsa)."
  type        = string
}

variable "vm_display_name" {
  description = "Nombre visible de la instancia."
  type        = string
  default     = "my-oci-vm"
}

variable "vm_shape" {
  description = "Shape Always Free ARM."
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "vm_ocpus" {
  description = "OCPUs para A1.Flex (1-4, total free 4)."
  type        = number
  default     = 1
}

variable "vm_memory_gbs" {
  description = "RAM en GB para A1.Flex (total free 24GB)."
  type        = number
  default     = 6
}

variable "boot_volume_gbs" {
  description = "Tamano boot volume en GB (free total 200GB)."
  type        = number
  default     = 50
}

variable "availability_domain" {
  description = "AD explicito. Null = primera AD disponible."
  type        = string
  default     = null
}

variable "vcn_cidr" {
  description = "CIDR de la VCN."
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR de la subnet publica."
  type        = string
  default     = "10.0.0.0/24"
}

variable "ssh_allowed_cidr" {
  description = "CIDR que puede entrar por 22."
  type        = string
  default     = "0.0.0.0/0"
}

variable "bucket_name" {
  description = "Nombre del bucket Standard (free 10GB)."
  type        = string
  default     = "my-oci-bucket"
}

variable "bucket_versioning" {
  description = "Versionado del bucket."
  type        = string
  default     = "Disabled"
}
