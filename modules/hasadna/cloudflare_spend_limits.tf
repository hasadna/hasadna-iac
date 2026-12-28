locals {
  cloudflare_spend_limits_cents = {
    workers         = 500  # 5 USD
    durable_objects = 500  # 5 USD
  }

  # The IaC shell exports the provider token. Keep it out of arguments and
  # external data source queries. Billing Write also covers policy reads.
  cloudflare_spend_api = <<-PY
    import json, os, sys, requests

    api = requests.Session()
    api.headers["Authorization"] = "Bearer " + os.environ["TF_VAR_cloudflare_api_token"]

    def call(method, url, **kwargs):
        response = api.request(method, url, timeout=20, **kwargs)
        response.raise_for_status()
        data = response.json()
        if not data["success"]:
            raise RuntimeError(data["errors"])
        return data["result"]

    def active_limits(url):
        return {p["product_id"]: p for p in call("GET", url)
                if p["action"] == "usage_block" and p["enabled"]}
  PY
}

data "vault_generic_secret" "iac_cloudflare" {
  path = "kv/Projects/iac/cloudflare"
}

resource "terraform_data" "cloudflare_spend_limits" {
  triggers_replace = {
    url          = "https://api.cloudflare.com/client/v4/accounts/${data.vault_generic_secret.iac_cloudflare.data.hasadna_account_id}/billing/spend-policies"
    limits_cents = local.cloudflare_spend_limits_cents
  }

  provisioner "local-exec" {
    interpreter = ["python3", "-c"]
    environment = {
      POLICIES_URL = self.triggers_replace.url
      LIMITS_CENTS = jsonencode(self.triggers_replace.limits_cents)
    }
    command = <<-PY
      ${local.cloudflare_spend_api}
      url = os.environ["POLICIES_URL"]
      limits = json.loads(os.environ["LIMITS_CENTS"])
      current = active_limits(url)
      for product, cents in limits.items():
          policy = current.get(product)
          body = dict(action="usage_block", product_id=product, enabled=True, threshold_cents=cents)
          if not policy:
              body["name"] = "Hasadna " + product.replace("_", " ") + " spending limit"
              call("POST", url, json=body)
          elif policy["threshold_cents"] != cents:
              # PUT replaces the policy. Preserve its recipient and reject concurrent edits.
              body["name"] = policy["name"]
              if policy.get("notification_email"):
                  body["notification_email"] = policy["notification_email"]
              call("PUT", url + "/" + policy["id"], json=body,
                   headers={"If-Match": '"%s"' % policy["version"]})

      # Fail the bootstrap if either limit is missing, disabled or the wrong amount.
      saved = active_limits(url)
      for product, cents in limits.items():
          if saved.get(product, {}).get("threshold_cents") != cents:
              raise RuntimeError(f"Could not verify the Cloudflare {product} spending limit")
    PY
  }
}

# Read back both policies after creation and check for drift on later plans.
data "external" "cloudflare_spend_limits" {
  query = { url = terraform_data.cloudflare_spend_limits.triggers_replace.url }
  program = ["python3", "-c", <<-PY
    ${local.cloudflare_spend_api}
    policies = active_limits(json.load(sys.stdin)["url"])
    print(json.dumps({key: str(p["threshold_cents"]) for key, p in policies.items()}))
  PY
  ]
}

check "cloudflare_spend_limits" {
  assert {
    condition = alltrue([
      for product, cents in local.cloudflare_spend_limits_cents : lookup(data.external.cloudflare_spend_limits.result, product, "") == tostring(cents)
    ])
    error_message = "Cloudflare usage limits have drifted. Review a plan with -replace=module.apps.terraform_data.cloudflare_spend_limits to restore them."
  }
}
