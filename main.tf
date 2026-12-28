terraform {
  required_version = ">=1.11.0"
  backend "pg" {}
  required_providers {
    aws = {
      source  = "hashicorp/aws"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
    }
    kamatera = {
      source  = "Kamatera/kamatera"
    }
    cloudflare = {
      source = "cloudflare/cloudflare"
    }
    github = {
      source  = "integrations/github"
    }
    vault = {
      source  = "hashicorp/vault"
    }
    statuscake = {
      source = "StatusCakeDev/statuscake"
    }
    grafana = {
      source  = "grafana/grafana"
    }
  }
}

provider "aws" {
  region = "eu-west-1"
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

provider "kubernetes" {
  alias = "rke2"
  config_path = var.rke2_kubeconfig_path
}
