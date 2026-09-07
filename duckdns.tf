locals {
  duckdns_enabled   = var.duckdns_token != ""
  duckdns_subdomain = trimsuffix(var.duckdns_domain, ".duckdns.org")
}

resource "terraform_data" "duckdns_ip" {
  count = local.duckdns_enabled ? 1 : 0

  triggers_replace = [module.oci_free.reserved_public_ip, local.duckdns_subdomain]

  provisioner "local-exec" {
    environment = {
      DUCKDNS_SUBDOMAIN = local.duckdns_subdomain
      DUCKDNS_TOKEN     = var.duckdns_token
      DUCKDNS_IP        = module.oci_free.reserved_public_ip
    }
    command = <<-EOT
      resp=$(curl -fsS "https://www.duckdns.org/update?domains=$DUCKDNS_SUBDOMAIN&token=$DUCKDNS_TOKEN&ip=$DUCKDNS_IP")
      [ "$resp" = "OK" ] || { echo "DuckDNS update failed: $resp" >&2; exit 1; }
    EOT
  }
}
