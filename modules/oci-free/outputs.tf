output "vcn_id" {
  value = oci_core_vcn.this.id
}

output "subnet_id" {
  value = oci_core_subnet.public.id
}

output "instance_id" {
  value = oci_core_instance.this.id
}

output "instance_public_ip" {
  description = "IP efimera (cambia al stop/start si no usas reserved)."
  value       = oci_core_instance.this.public_ip
}

output "reserved_public_ip" {
  description = "IP RESERVED fija — apunta tu DNS a esta."
  value       = oci_core_public_ip.this.ip_address
}

output "bucket_name" {
  value = oci_objectstorage_bucket.this.name
}

output "bucket_namespace" {
  value = data.oci_objectstorage_namespace.this.namespace
}

output "s3_endpoint" {
  description = "Endpoint S3-compatible para el bucket."
  value       = "https://${data.oci_objectstorage_namespace.this.namespace}.compat.objectstorage.${var.region}.oraclecloud.com"
}

output "s3_region" {
  value = var.region
}
