output "vcn_id" {
  value = module.oci_free.vcn_id
}

output "subnet_id" {
  value = module.oci_free.subnet_id
}

output "instance_id" {
  value = module.oci_free.instance_id
}

output "instance_public_ip" {
  description = "IP efimera de la VNIC (cambia al stop/start si no usas reserved)."
  value       = module.oci_free.instance_public_ip
}

output "reserved_public_ip" {
  description = "IP RESERVED fija — apunta tu DNS a esta."
  value       = module.oci_free.reserved_public_ip
}

output "bucket_name" {
  value = module.oci_free.bucket_name
}

output "bucket_namespace" {
  value = module.oci_free.bucket_namespace
}

output "s3_endpoint" {
  description = "Endpoint S3-compatible para el bucket."
  value       = module.oci_free.s3_endpoint
}

output "s3_region" {
  value = module.oci_free.s3_region
}
