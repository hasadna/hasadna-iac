output "rke2_server_passwords" {
    value = module.hasadna.rke2_server_passwords
    sensitive = true
}

output "rke2_ssh_config" {
  value = module.hasadna.rke2_ssh_config
  sensitive = true
}

output "openbus_stride_public_url" {
  value = module.openbus.stride_public_url
}

output "openbus_stride_public_cloudfront_url" {
  value = module.openbus.stride_public_cloudfront_url
}

output "openbus_stride_db_backup_check_url" {
  value = module.openbus.stride_db_backup_check_url
}

output "hasadna_proxy1_public_ip" {
  value = module.hasadna.hasadna_proxy1_public_ip
  sensitive = true
}

output "oknesset_publicdb_readonly_users" {
  value = module.apps.oknesset_publicdb_readonly_users
  sensitive = true
}

output "openbus_stride_db_ssh_config" {
  value = module.openbus.stride_db_ssh_config
}

output "openbus_stride_db_read_only_github_users_creds" {
  value = module.openbus.stride_db_read_only_github_users_creds
  sensitive = true
}
