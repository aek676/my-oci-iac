# my-oci-iac

Infrastructure as code for an [Oracle Cloud Infrastructure (OCI)](https://www.oracle.com/cloud/free/) **Always-Free** tier setup, written in Terraform. It provisions a VCN with a public subnet, an ARM VM with Docker, a reserved public IP, and an Object Storage bucket that serves the deployment files to the VM.

## Overview

Resources deployed by the `oci-free` module:

- **VCN** (`10.0.0.0/16`) with an internet gateway, public route table, and security list (ports 22/80/443 open, ICMP type 3/4 from the VCN).
- **Public subnet** (`10.0.0.0/24`) that allows public IPs on the VNIC.
- **ARM VM** (`VM.Standard.A1.Flex`, Always-Free shape) running Oracle Linux 9.
  - On first boot, `cloud-init` runs `scripts/init.sh`, which installs Docker Engine and the Compose plugin.
  - The `apps/caddy/` files (Caddyfile, compose.yaml, Dockerfile) are uploaded to the bucket and fetched into `/opt/apps/caddy` on the VM via short-lived **preauthenticated requests** (PARs, 7-day expiry).
- **Reserved public IP** (static) attached to the VM's VNIC. Point your DNS at this address.
- **Object Storage bucket** (`Standard` tier, free 10 GB) holding the deployment files.

State is stored remotely in **Terraform Cloud** (organization `aek676`, workspace `my-oci-iac`), so runs can execute remotely without local OCI credentials.

## Prerequisites

- An OCI account on the **Always-Free** tier.
- Terraform `>= 1.9`.
- A Terraform Cloud account with access to the `aek676/my-oci-iac` workspace (for remote state/execution).

## Configure OCI for Terraform

The `provider "oci" {}` block reads credentials from environment variables, so you never store secrets in `.tfvars`.

1. **Create an IAM user** in the OCI Console: *Identity & Security > Identity > Users > Create user*.
2. **Add the user to a group** and attach a policy granting the needed permissions, for example (scoped to your compartment or tenancy):
   ```
   Allow group <your-group> to manage all-resources in tenancy
   ```
3. **Generate an API key pair**:
   ```bash
   openssl genrsa -out oci_api_key.pem 2048
   openssl rsa -pubout -in oci_api_key.pem -out oci_api_key_public.pem
   ```
4. **Upload the public key** to the user: *User > API Keys > Add API Key > Paste public key*. OCI shows a **fingerprint**. Copy it.
5. **Collect the identifiers** you will need:
   - Tenancy OCID
   - User OCID
   - API key fingerprint
   - Private key contents (`oci_api_key.pem`)
   - Region (e.g. `eu-madrid-1`)
6. **Set them as Terraform Cloud environment variables** (mark as sensitive) in the `my-oci-iac` workspace:
   - `OCI_TENANCY_OCID`
   - `OCI_USER_OCID`
   - `OCI_FINGERPRINT`
   - `OCI_PRIVATE_KEY` (full PEM contents, including the `-----BEGIN/END-----` lines)
   - `OCI_REGION`

   The OCI provider picks these up automatically during remote runs.

## Quick start

1. Copy the example variables and fill in the non-secret values:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```
   Edit `terraform.tfvars` to set `tenancy_ocid`, `compartment_ocid`, `region`, and `ssh_public_key`. **Do not** put OCI API credentials here. They live only in TFC env vars.

2. Initialize and apply (remote execution via Terraform Cloud):
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```
   Or trigger a run directly from the Terraform Cloud workspace.

## Configuration

Key variables (see `variables.tf` and `terraform.tfvars.example` for all defaults):

| Variable             | Default              | Notes                                                   |
| -------------------- | -------------------- | ------------------------------------------------------- |
| `region`             | `eu-madrid-1`        | OCI region.                                             |
| `vm_shape`           | `VM.Standard.A1.Flex`| Only Always-Free ARM shape.                             |
| `vm_ocpus`           | `1`                  | 1-4 OCPUs free total across A1 VMs.                     |
| `vm_memory_gbs`      | `6`                  | 24 GB free total across A1 VMs.                         |
| `boot_volume_gbs`    | `50`                 | 200 GB free total (boot + block).                       |
| `bucket_name`        | `my-oci-bucket`      | Must be unique in the namespace.                        |
| `ssh_allowed_cidr`   | `0.0.0.0/0`          | Restrict to your IP/32 to lock down port 22.            |
| `availability_domain`| `null`               | Null = first available AD.                              |
| `duckdns_domain`     | `""`                 | Optional. DuckDNS domain to point at the reserved IP.   |

## Outputs

- `instance_public_ip`: ephemeral VNIC IP (changes on stop/start).
- `reserved_public_ip`: **static** reserved IP; point your DNS here.
- `bucket_name`, `bucket_namespace`, `s3_endpoint`, `s3_region`: S3-compatible bucket details.
- `vcn_id`, `subnet_id`, `instance_id`: resource identifiers.

## App deployment (optional)

The `apps/caddy/` directory contains the Caddy reverse proxy (deployed to `/opt/apps/caddy` on the VM) using DuckDNS for automatic TLS. It uses the `caddy-docker-proxy` plugin, so routes are discovered automatically from Docker labels of other containers — no need to edit the `Caddyfile` when you add an app.

1. Copy and fill the environment file:
   ```bash
   cp apps/caddy/.env.example apps/caddy/.env
   ```
   Set `DUCKDNS_DOMAIN` and `DUCKDNS_TOKEN`.

   **DNS update from Terraform (optional, `duckdns.tf`):** set `duckdns_domain` (same value as `DUCKDNS_DOMAIN`) and `duckdns_token` (sensitive Terraform variable in the `my-oci-iac` workspace, same value as `DUCKDNS_TOKEN`) and every apply that creates or replaces the reserved IP pushes it to DuckDNS, so you never have to update it by hand after a `destroy`/`apply`. The subdomain itself must be created manually at [duckdns.org](https://www.duckdns.org); the API cannot create it. Leave `duckdns_token` empty to disable.

2. On the VM, run the proxy from `/opt/apps/caddy`:
   ```bash
   cd /opt/apps/caddy && docker compose up -d
   ```

### Adding an app (own IaC)

Each app is deployed by its own infrastructure (separate repo/module). To expose it through Caddy, join the shared `appnet` network and label the service:

```yaml
services:
  miapp:
    image: your-app:latest
    networks:
      - appnet
    labels:
      caddy: "miapp.${DUCKDNS_DOMAIN}"
      caddy.reverse_proxy: "{{upstreams 8080}}"
networks:
  appnet:
    name: appnet
    external: true
```

Caddy issues the TLS certificate (DuckDNS DNS challenge) and proxies `miapp.<domain>` to the app automatically.

## Always-Free notes

- **Compute:** up to 4 OCPUs and 24 GB RAM of `VM.Standard.A1.Flex` total (e.g. one VM at 4 OCPUs/24 GB, or four at 1 OCPU/6 GB).
- **Block storage:** 200 GB total boot + block volumes.
- **Object Storage:** 10 GB Standard tier (this project uses it for deployment files).
- **Security:** by default port 22 is open to the world (`ssh_allowed_cidr = "0.0.0.0/0"`). Set it to your own IP, e.g. `1.2.3.4/32`, before applying in production.

## Cost controls

This project ships guardrails to stay within the Always-Free tier and warn before any charge:

- **Budget and alerts** (`budget.tf`): an OCI Budget of `budget_limit_usd` (default 1 USD/month) with alert rules at 50% and 100% that email the address in `billing_alert_email`. Set `billing_alert_email` as a Terraform variable in the `my-oci-iac` workspace (sensitive); it is intentionally not hardcoded in the repo.
- **Compute quota** (`quota.tf`): an `oci_limits_quota` that caps A1.Flex compute to 4 OCPUs in the tenancy, matching the Always-Free allowance. It blocks launching paid compute shapes by mistake.
- **Cost tags**: the main resources are tagged with `freeform_tags = { project = "my-oci-iac", tier = "always-free" }` for filtering in OCI Cost Analysis.

The budget alerts are reactive (they fire after spend starts); the quota is preventive. Staying in your home region and within the allowances above is what guarantees $0.
