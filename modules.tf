module "hasadna" {
  source = "./modules/hasadna"
  ssh_private_key = var.ssh_private_key
  hasadna_ssh_access_point_ssh_port = var.hasadna_ssh_access_point_ssh_port
  ssh_authorized_keys = var.ssh_authorized_keys
  vault_addr = var.vault_addr
  rke2_kubeconfig_path = var.rke2_kubeconfig_path
}

provider "grafana" {
  url = module.hasadna.grafana_terraform_admin.url
  auth = module.hasadna.grafana_terraform_admin.auth
}

module "openbus" {
  source = "./modules/openbus"
  hasadna_ssh_access_point_provision = module.hasadna.hasadna_ssh_access_point_provision
  hasadna_authorized_keys = module.hasadna.hasadna_authorized_keys
  hasadna_ssh_access_point_public_ip = module.hasadna.hasadna_ssh_access_point_public_ip
  hasadna_ssh_access_point_ssh_port = var.hasadna_ssh_access_point_ssh_port
  ssh_private_key = var.ssh_private_key
  cloudflare_zone_hasadna_org_il = module.hasadna.cloudflare_zone_hasadna_org_il
  cluster_ingress_hostname = module.hasadna.rke2_cluster_ingress_hostname
  kamatera_image_israel_ubuntu_2404_id = module.hasadna.kamatera_image_israel_ubuntu_2404_id
}

module "datacity" {
  source = "./modules/datacity"
  google_service_account = base64decode(var.datacity_google_service_account_b64)
}

module "apps" {
  source = "./modules/apps"
  providers = {
    kubernetes = kubernetes.rke2
  }
  vault_addr = var.vault_addr
  cloudflare_zone_hasadna_org_il = module.hasadna.cloudflare_zone_hasadna_org_il
}
