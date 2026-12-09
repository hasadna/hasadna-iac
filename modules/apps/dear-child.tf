ephemeral "random_password" "dear_child_secret_pepper" {
  length           = 32
  special          = false
  override_special = "_%@"
}

ephemeral "random_password" "quota_pepper_separate" {
  length           = 32
  special          = false
  override_special = "_%@"
}

data "vault_generic_secret" "iac_cloudflare" {
  path = "kv/Projects/iac/cloudflare"
}

resource "cloudflare_turnstile_widget" "main" {
  account_id = data.vault_generic_secret.iac_cloudflare.data.hasadna_account_id
  name       = "Dear Child"
  domains    = ["dear-child.hasadna.org.il"]
  mode       = "managed"
}

resource "vault_kv_secret_v2" "dear_child_app" {
  mount = "/kv"
  name = "Projects/dear-child/app"
  data_json_wo_version = 1
  data_json_wo = jsonencode({
    SECRET_PEPPER = ephemeral.random_password.dear_child_secret_pepper.result
    QUOTA_PEPPER_SEPARATE = ephemeral.random_password.quota_pepper_separate.result
    TURNSTILE_SECRET_KEY = cloudflare_turnstile_widget.main.secret
  })
}

resource "cloudflare_dns_record" "dear_child" {
  zone_id = var.cloudflare_zone_hasadna_org_il.zone_id
  name    = "dear-child.${var.cloudflare_zone_hasadna_org_il.name}"
  content   = "ingress.hasadna.org.il"
  type    = "CNAME"
  ttl = 1
  proxied = true
}
