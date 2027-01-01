resource "docker_container" "web" {

  # TODO Handle multiple web nodes

  lifecycle {
    replace_triggered_by = [
      local_file.settings
    ]
  }

  image = var.image_id
  name  = "${var.identifier}-web"

  entrypoint = [
    "uvicorn",
    "${var.project_name}.asgi:application",
    "--host", "0.0.0.0",
    "--port", var.port,
    "--interface", "asgi3",
    "--proxy-headers",
    "--forwarded-allow-ips", join(",", local.forwarded_allow_ips),
    "--log-level", lower(var.web.log_level),
    "--workers", var.web.concurrency
  ]

  must_run = var.enabled
  start    = var.enabled
  restart  = var.enabled ? "always" : "no"
  # wait   = true

  privileged = var.privileged

  dynamic "capabilities" {
    for_each = length(var.cap_add) + length(var.cap_drop) > 0 ? [1] : []
    content {
      add  = local.cap_add
      drop = local.cap_drop
    }
  }

  user = "${var.app_uid}:${var.app_gid}"

  # shm_size = 256 # MB

  env = []

  dynamic "host" {
    for_each = var.hosts
    content {
      host = host.key
      ip   = host.value
    }
  }

  hostname = "${var.identifier}-web"

  networks_advanced {
    name = var.network_id
  }

  network_mode = "bridge"

  # Config owner root:root (depending of how you called terraform apply)
  volumes {
    container_path = local.container_settings_path
    host_path      = local_file.settings.filename
    read_only      = true
  }

  # Media owner <app>:<app>
  volumes {
    container_path = local.container_media_directory
    host_path      = local.host_media_directory
    read_only      = false
  }

  # Protected owner <app>:<app>
  volumes {
    container_path = local.container_protected_directory
    host_path      = local.host_protected_directory
    read_only      = false
  }

  # Static owner <app>:<app>
  volumes {
    container_path = local.container_static_directory
    host_path      = local.host_static_directory
    read_only      = false
  }

  dynamic "volumes" {
    for_each = var.extra_volumes
    content {
      container_path = volumes.value.container_path
      from_container = volumes.value.from_container
      host_path      = volumes.value.host_path
      read_only      = volumes.value.read_only
      volume_name    = volumes.value.volume_name
    }
  }

  depends_on = [terraform_data.data_directories, terraform_data.settings_owner]
}
