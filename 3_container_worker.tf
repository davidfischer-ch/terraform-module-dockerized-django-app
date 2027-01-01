resource "docker_container" "workers" {

  for_each = var.workers

  lifecycle {
    replace_triggered_by = [
      local_file.settings
    ]
  }

  image = var.image_id
  name  = "${var.identifier}-worker-${each.key}"

  entrypoint = concat([
    "celery",
    "--app", var.project_name,
    "worker",
    "--hostname", each.value.name,
    "--loglevel", upper(each.value.log_level),
    "--queues", join(",", each.value.queues),
    "--statedb", "${local.container_workers_directory}/worker-${each.key}.db"
  ], each.value.extra_options)

  # An init as PID 1 reaps the grandchildren a task orphans, which celery never does.
  init = true

  must_run = var.enabled
  start    = var.enabled
  restart  = var.enabled ? "always" : "no"
  # wait   = true

  privileged    = var.privileged
  security_opts = each.value.security_opt

  cpus        = each.value.cpus == null ? null : tostring(each.value.cpus)
  memory      = each.value.memory
  memory_swap = each.value.memory

  dynamic "capabilities" {
    for_each = length(local.workers_cap_add[each.key]) + length(local.cap_drop) > 0 ? [1] : []
    content {
      add  = local.workers_cap_add[each.key]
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

  hostname = "${var.identifier}-worker-${each.key}"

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
    read_only      = true
  }

  # Workers owner <app>:<app>
  volumes {
    container_path = local.container_workers_directory
    host_path      = local.host_workers_directory
    read_only      = false
  }

  dynamic "volumes" {
    for_each = merge(var.extra_volumes, each.value.extra_volumes)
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
