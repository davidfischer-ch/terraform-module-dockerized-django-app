resource "docker_container" "beat" {

  lifecycle {
    replace_triggered_by = [
      local_file.settings
    ]
  }

  image = var.image_id
  name  = "${var.identifier}-beat"

  entrypoint = concat([
    "celery",
    "--app", var.project_name,
    "beat",
    "--loglevel", upper(var.beat.log_level),
    "--schedule", "${local.container_workers_directory}/beat.db"
  ], var.beat.extra_options)

  must_run = var.enabled
  start    = var.enabled
  restart  = "always"
  # wait   = true

  # Beat sending, the broker carrying and a worker running: the heartbeat file is fresh.
  dynamic "healthcheck" {
    for_each = var.beat.heartbeat == null ? [] : [var.beat.heartbeat]
    content {
      test = [
        "CMD-SHELL",
        join(" ", [
          "test $(( $(date +%s) - $(stat -c %Y",
          "${local.container_workers_directory}/${healthcheck.value.file}",
          "2>/dev/null || echo 0) )) -lt ${healthcheck.value.max_age}",
        ]),
      ]
      # Durations in Go's format, equal to what Docker stores: a plan shows them unchanged.
      interval = "1m0s"
      timeout  = "10s"
      retries  = 3
      start_period = (
        healthcheck.value.max_age >= 3600
        ? format(
          "%dh%dm%ds",
          floor(healthcheck.value.max_age / 3600),
          floor(healthcheck.value.max_age % 3600 / 60),
          healthcheck.value.max_age % 60,
        )
        : format("%dm%ds", floor(healthcheck.value.max_age / 60), healthcheck.value.max_age % 60)
      )
    }
  }

  dynamic "labels" {
    for_each = var.beat.heartbeat == null ? [] : [1]
    content {
      label = "autoheal"
      value = "true"
    }
  }

  privileged = var.privileged

  dynamic "capabilities" {
    for_each = length(var.cap_add) + length(var.cap_drop) > 0 ? [1] : []
    content {
      add  = [for cap in var.cap_add : "CAP_${cap}"]
      drop = [for cap in var.cap_drop : "CAP_${cap}"]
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

  hostname = "${var.identifier}-beat"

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

  # Workers owner <app>:<app>
  volumes {
    container_path = local.container_workers_directory
    host_path      = local.host_workers_directory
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
