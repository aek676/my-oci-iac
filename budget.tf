resource "oci_budget_budget" "this" {
  compartment_id = var.tenancy_ocid
  amount         = var.budget_limit_usd
  reset_period   = "MONTHLY"
  target_type    = "COMPARTMENT"
  targets        = [var.tenancy_ocid]
  description    = "Always-Free guardrail: alert on any spend in the tenancy."
  display_name   = "always-free-guard"
}

resource "oci_budget_alert_rule" "warn_50" {
  budget_id      = oci_budget_budget.this.id
  threshold      = 50
  threshold_type = "PERCENTAGE"
  type           = "ACTUAL"
  recipients     = var.billing_alert_email
  description    = "50% of the monthly budget reached."
}

resource "oci_budget_alert_rule" "warn_100" {
  budget_id      = oci_budget_budget.this.id
  threshold      = 100
  threshold_type = "PERCENTAGE"
  type           = "ACTUAL"
  recipients     = var.billing_alert_email
  description    = "100% of the monthly budget reached (any spend)."
}
