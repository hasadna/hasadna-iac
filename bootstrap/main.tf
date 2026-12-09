terraform {
  required_version = ">=1.9.3"
  backend "pg" {}
  required_providers {
    google = {
      source = "hashicorp/google"
    }
    vault = {
      source = "hashicorp/vault"
    }
  }
}

data "vault_generic_secret" "iac_bootstrap" {
  path = "kv/Projects/iac/bootstrap"
}

provider "google" {
  project = "datacity-k8s"
  region = "europe-west1"
}

resource "google_service_account" "terraform" {
  account_id   = "hasadna-iac-terraform"
  display_name = "hasadna-iac-terraform"
}

resource "google_project_iam_custom_role" "terraform" {
    role_id     = "hasadna_iac_terraform"
    title = "hasadna_iac_terraform"
    permissions = [
        "compute.instanceGroupManagers.get",
        "container.clusters.get",
        "iam.serviceAccountKeys.create",
        "iam.serviceAccountKeys.get",
        "iam.serviceAccounts.create",
        "iam.serviceAccounts.delete",
        "iam.serviceAccounts.get",
        "resourcemanager.projects.getIamPolicy",
        "resourcemanager.projects.setIamPolicy",
        "storage.buckets.create",
        "storage.buckets.delete",
        "storage.buckets.get",
        "storage.buckets.getIamPolicy",
        "storage.buckets.setIamPolicy",
        "storage.hmacKeys.create",
        "storage.objects.list",
        "storage.objects.delete",
    ]
}

resource "google_project_iam_member" "terraform" {
  project = "datacity-k8s"
  role    = google_project_iam_custom_role.terraform.name
  member  = "serviceAccount:${google_service_account.terraform.email}"
}
