resource "google_project" "dear-child" {
  name       = "hasadna-dear-child"
  project_id = "hasadna-dear-child"
  org_id     = data.vault_generic_secret.iac_bootstrap.data.google_hasadna_org_il
  billing_account = data.vault_generic_secret.iac_bootstrap.data.google_hasadna_billing_account
}

# https://console.cloud.google.com/auth/clients/create?project=hasadna-dear-child
# Application type: Web application
# Name: Dear Child
# Save in Vault Projects/dear-child/google_oauth_client  - id, secret
