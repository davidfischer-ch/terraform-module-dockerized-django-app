# On-demand operations on the application, run with `terraform apply -invoke=<action address>`.
# Each runs `manage.py` in the web container, as the containers' user.

# Deployment ---------------------------------------------------------------------------------------

# Apply the pending migrations to the database.
action "docker_exec" "migrate" {
  config {
    container = docker_container.web.name
    user      = "${var.app_uid}:${var.app_gid}"
    command   = ["python", "manage.py", "migrate", "--no-input"]
  }
}

# Collect the static files into {data_directory}/static, which the reverse proxy serves.
action "docker_exec" "collectstatic" {
  config {
    container = docker_container.web.name
    user      = "${var.app_uid}:${var.app_gid}"
    command   = ["python", "manage.py", "collectstatic", "--no-input"]
  }
}
