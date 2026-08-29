resource "oci_limits_quota" "free_only" {
  compartment_id = var.tenancy_ocid
  name           = "always-free-compute"
  description    = "Limit A1.Flex to the Always-Free 4 OCPU allowance in the project compartment."

  statements = [
    "set compute-core quota standard-a1-core-count to 4 in tenancy",
  ]
}
