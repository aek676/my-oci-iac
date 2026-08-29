module "oci_free" {
  source = "./modules/oci-free"

  tenancy_ocid        = var.tenancy_ocid
  compartment_ocid    = var.compartment_ocid
  region              = var.region
  ssh_public_key      = var.ssh_public_key
  vm_display_name     = var.vm_display_name
  vm_shape            = var.vm_shape
  vm_ocpus            = var.vm_ocpus
  vm_memory_gbs       = var.vm_memory_gbs
  boot_volume_gbs     = var.boot_volume_gbs
  availability_domain = var.availability_domain
  vcn_cidr            = var.vcn_cidr
  subnet_cidr         = var.subnet_cidr
  ssh_allowed_cidr    = var.ssh_allowed_cidr
  bucket_name         = var.bucket_name
  bucket_versioning   = var.bucket_versioning
}
