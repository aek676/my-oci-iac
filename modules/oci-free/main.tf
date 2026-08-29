resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_ocid
  cidr_block     = var.vcn_cidr
  display_name   = "my-oci-vcn"
  dns_label      = "myocivcn"
  is_ipv6enabled = false
}

resource "oci_core_internet_gateway" "this" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "my-oci-igw"
  enabled        = true
}

resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "my-oci-rt-public"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.this.id
  }
}

resource "oci_core_security_list" "public" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.this.id
  display_name   = "my-oci-sl-public"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    protocol         = "all"
    destination_type = "CIDR_BLOCK"
  }

  ingress_security_rules {
    protocol    = "6"
    source      = var.ssh_allowed_cidr
    source_type = "CIDR_BLOCK"
    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    tcp_options {
      min = 80
      max = 80
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    tcp_options {
      min = 443
      max = 443
    }
  }

  ingress_security_rules {
    protocol    = "1"
    source      = var.vcn_cidr
    source_type = "CIDR_BLOCK"
    icmp_options {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_subnet" "public" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = var.subnet_cidr
  display_name               = "my-oci-subnet-public"
  dns_label                  = "myocipub"
  route_table_id             = oci_core_route_table.public.id
  security_list_ids          = [oci_core_security_list.public.id]
  prohibit_public_ip_on_vnic = false
  prohibit_internet_ingress  = false
}

data "oci_identity_availability_domain" "ad" {
  count          = var.availability_domain == null ? 1 : 0
  compartment_id = var.tenancy_ocid
  ad_number      = 1
}

locals {
  availability_domain = var.availability_domain != null ? var.availability_domain : data.oci_identity_availability_domain.ad[0].name

  caddyfile_par_url  = oci_objectstorage_preauthrequest.caddyfile.full_path
  compose_par_url    = oci_objectstorage_preauthrequest.compose.full_path
  dockerfile_par_url = oci_objectstorage_preauthrequest.dockerfile.full_path

  init_script = join("\n", [
    file("${path.module}/../../scripts/init.sh"),
    "mkdir -p /opt/app/caddy",
    "curl -fsSL \"${local.caddyfile_par_url}\" -o /opt/app/Caddyfile",
    "curl -fsSL \"${local.compose_par_url}\" -o /opt/app/compose.yaml",
    "curl -fsSL \"${local.dockerfile_par_url}\" -o /opt/app/caddy/Dockerfile",
    "chown -R opc:opc /opt/app",
  ])
}

data "oci_core_images" "oracle_linux" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Oracle Linux"
  operating_system_version = "9"
  shape                    = var.vm_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_instance" "this" {
  availability_domain = local.availability_domain
  compartment_id      = var.compartment_ocid
  display_name        = var.vm_display_name
  shape               = var.vm_shape

  shape_config {
    ocpus         = var.vm_ocpus
    memory_in_gbs = var.vm_memory_gbs
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = false
    display_name     = "${var.vm_display_name}-vnic"
    hostname_label   = "myocivm"
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.oracle_linux.images[0].id
    boot_volume_size_in_gbs = var.boot_volume_gbs
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data = base64encode(join("\n", [
      "#cloud-config",
      yamlencode({
        write_files = [
          {
            path        = "/tmp/init.sh"
            permissions = "0755"
            content     = local.init_script
          }
        ]
        runcmd = [
          "/tmp/init.sh"
        ]
      })
    ]))
  }

  lifecycle {
    ignore_changes = [source_details[0].source_id]
  }
}

data "oci_core_vnic_attachments" "this" {
  compartment_id = var.compartment_ocid
  instance_id    = oci_core_instance.this.id
}

data "oci_core_private_ips" "this" {
  vnic_id = data.oci_core_vnic_attachments.this.vnic_attachments[0].vnic_id
}

resource "oci_core_public_ip" "this" {
  compartment_id = var.compartment_ocid
  display_name   = "${var.vm_display_name}-reserved-ip"
  lifetime       = "RESERVED"
  private_ip_id  = data.oci_core_private_ips.this.private_ips[0].id
}

data "oci_objectstorage_namespace" "this" {
  compartment_id = var.compartment_ocid
}

resource "oci_objectstorage_bucket" "this" {
  compartment_id = var.compartment_ocid
  namespace      = data.oci_objectstorage_namespace.this.namespace
  name           = var.bucket_name
  access_type    = "NoPublicAccess"
  versioning     = var.bucket_versioning
  storage_tier   = "Standard"
}

resource "time_static" "par_expiry" {}

resource "oci_objectstorage_object" "caddyfile" {
  bucket    = oci_objectstorage_bucket.this.name
  namespace = data.oci_objectstorage_namespace.this.namespace
  object    = "deploy/Caddyfile"
  content   = file("${path.module}/../../app/Caddyfile")
}

resource "oci_objectstorage_object" "compose" {
  bucket    = oci_objectstorage_bucket.this.name
  namespace = data.oci_objectstorage_namespace.this.namespace
  object    = "deploy/compose.yaml"
  content   = file("${path.module}/../../app/compose.yaml")
}

resource "oci_objectstorage_object" "dockerfile" {
  bucket    = oci_objectstorage_bucket.this.name
  namespace = data.oci_objectstorage_namespace.this.namespace
  object    = "deploy/caddy/Dockerfile"
  content   = file("${path.module}/../../app/caddy/Dockerfile")
}

resource "oci_objectstorage_preauthrequest" "caddyfile" {
  bucket       = oci_objectstorage_bucket.this.name
  namespace    = data.oci_objectstorage_namespace.this.namespace
  object_name  = "deploy/Caddyfile"
  name         = "deploy-caddyfile-1w"
  access_type  = "ObjectRead"
  time_expires = timeadd(time_static.par_expiry.rfc3339, "168h")
}

resource "oci_objectstorage_preauthrequest" "compose" {
  bucket       = oci_objectstorage_bucket.this.name
  namespace    = data.oci_objectstorage_namespace.this.namespace
  object_name  = "deploy/compose.yaml"
  name         = "deploy-compose-1w"
  access_type  = "ObjectRead"
  time_expires = timeadd(time_static.par_expiry.rfc3339, "168h")
}

resource "oci_objectstorage_preauthrequest" "dockerfile" {
  bucket       = oci_objectstorage_bucket.this.name
  namespace    = data.oci_objectstorage_namespace.this.namespace
  object_name  = "deploy/caddy/Dockerfile"
  name         = "deploy-dockerfile-1w"
  access_type  = "ObjectRead"
  time_expires = timeadd(time_static.par_expiry.rfc3339, "168h")
}
