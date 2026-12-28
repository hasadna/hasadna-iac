resource "cloudflare_workers_custom_domain" "walky_doggy" {
  account_id  = data.vault_generic_secret.iac_cloudflare.data.hasadna_account_id
  service     = "walky-doggy"
  zone_id     = var.cloudflare_zone_hasadna_org_il.zone_id
  hostname    = "walky-doggy.${var.cloudflare_zone_hasadna_org_il.name}"
}

resource "github_actions_secret" "cloudflare_account_id" {
  repository  = "walky-doggy"
  secret_name = "CLOUDFLARE_ACCOUNT_ID"
  plaintext_value = data.vault_generic_secret.iac_cloudflare.data.hasadna_account_id
}

# create cloudflare api token named "hasadna walky doggy CI" with workers edit template, limited to relevant account/domain
# store it in github actions secret for walky-doggy repo under the name CLOUDFLARE_API_TOKEN
