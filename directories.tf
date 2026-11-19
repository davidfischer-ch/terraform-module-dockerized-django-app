resource "terraform_data" "data_directories" {
  triggers_replace = [
    local.host_media_directory,
    local.host_protected_directory,
    local.host_static_directory,
    local.host_workers_directory,
    "${var.app_uid}:${var.app_gid}"
  ]

  provisioner "local-exec" {
    command = <<EOT
      mkdir -p ${local.host_data_directories_quoted}
      chown -R ${var.app_uid}:${var.app_gid} ${local.host_data_directories_quoted}
    EOT
  }
}
