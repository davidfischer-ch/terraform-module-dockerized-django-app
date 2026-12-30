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
    engine  = { name = "engine", queues = ["engine"], cpus = 4, memory = 2560 }
  }
}

run "worker_limits_set_on_its_container_alone" {
  command = plan

  assert {
    condition = (
      docker_container.workers["engine"].cpus == "4" &&
      docker_container.workers["engine"].memory == 2560 &&
      docker_container.workers["engine"].memory_swap == 2560
    )
    error_message = "A worker's cpus and memory must cap its container, with no swap beyond."
  }

  assert {
    condition = (
      docker_container.workers["default"].cpus == null &&
      docker_container.workers["default"].memory == null &&
      docker_container.workers["default"].memory_swap == null
    )
    error_message = "A worker without limits must keep its container unlimited."
  }
}

run "worker_limits_refuse_cpus_under_a_hundredth" {
  command = plan

  variables {
    workers = {
      engine = { name = "engine", queues = ["engine"], cpus = 0.005 }
    }
  }

  expect_failures = [var.workers]
}

run "worker_limits_refuse_memory_under_6_mb" {
  command = plan

  variables {
    workers = {
      engine = { name = "engine", queues = ["engine"], memory = 5 }
    }
  }

  expect_failures = [var.workers]
}

run "worker_limits_refuse_memory_not_whole" {
  command = plan

  variables {
    workers = {
      engine = { name = "engine", queues = ["engine"], memory = 2.5 }
    }
  }

  expect_failures = [var.workers]
}
