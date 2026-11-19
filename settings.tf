resource "random_string" "secret_key" {
  length           = 32
  override_special = "!@%&*()-_=+[]{}<>:"
}

# Values double-quoted for python-dotenv, which reads `\"` and `\\` inside them as `"` and `\`.
resource "local_file" "settings" {
  filename = "${local.host_config_directory}/settings.env"
  content = join("\n", [
    for k, v in local.settings : "${k}=\"${replace(replace(v, "\\", "\\\\"), "\"", "\\\"")}\""
  ])
  file_permission      = "0600"
  directory_permission = "0755"
}

# The containers' user owns settings.env, the one account reading its secrets.
resource "terraform_data" "settings_owner" {
  triggers_replace = [local_file.settings.id, "${var.app_uid}:${var.app_gid}"]

  provisioner "local-exec" {
    command = join(" ", [
      "chown ${var.app_uid}:${var.app_gid}",
      "'${replace(local_file.settings.filename, "'", "'\\''")}'",
    ])
  }
}
