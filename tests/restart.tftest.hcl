mock_provider "docker" {
  override_during = plan
}

mock_provider "local" {
  override_during = plan
}

mock_provider "random" {
  override_during = plan

  mock_resource "random_string" {
    defaults = {
      result = "secret-key"
    }
  }
}

variables {
  identifier           = "app"
  image_id             = "sha256:0123456789abcdef"
  network_id           = "app"
  data_directory       = "/data/app/app"
  project_name         = "App"
  site_name            = "App"
  admin_name           = "Admin"
  admin_email          = "admin@example.com"
  csrf_trusted_origins = ["https://app.example.com"]
  default_from_email   = "noreply@example.com"
  domains              = ["app.example.com"]
  email_subject_prefix = "[App] "
  broker_host          = "app-broker"
  broker_password      = "broker-password"
  cache_host           = "app-broker"
  cache_password       = "broker-password"
  database_host        = "app-database"
  database_name        = "app"
  database_user        = "app"
  database_password    = "database-password"
  web                  = {}
  beat                 = {}
  workers = {
    default = { name = "default", queues = ["default"] }
  }
}

run "containers_run_and_restart_always_by_default" {
  command = plan

  assert {
    condition = (
      docker_container.web.must_run && docker_container.web.start
      && docker_container.web.restart == "always"
    )
    error_message = "An enabled container must run and start, with restart policy \"always\"."
  }

  assert {
    condition = (
      docker_container.beat.must_run && docker_container.beat.start
      && docker_container.beat.restart == "always"
    )
    error_message = "An enabled container must run and start, with restart policy \"always\"."
  }

  assert {
    condition = alltrue([
      for worker in docker_container.workers :
      worker.must_run && worker.start && worker.restart == "always"
    ])
    error_message = "An enabled container must run and start, with restart policy \"always\"."
  }
}

run "disabled_containers_are_neither_started_nor_restarted" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition = (
      !docker_container.web.must_run && !docker_container.web.start
      && docker_container.web.restart == "no"
    )
    error_message = "A disabled container must not run or start, with restart policy \"no\"."
  }

  assert {
    condition = (
      !docker_container.beat.must_run && !docker_container.beat.start
      && docker_container.beat.restart == "no"
    )
    error_message = "A disabled container must not run or start, with restart policy \"no\"."
  }

  assert {
    condition = alltrue([
      for worker in docker_container.workers :
      !worker.must_run && !worker.start && worker.restart == "no"
    ])
    error_message = "A disabled container must not run or start, with restart policy \"no\"."
  }
}
