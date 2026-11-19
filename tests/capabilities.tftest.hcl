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
    radio = { name = "radio", queues = ["radio"], cap_add = ["NET_ADMIN"] }
  }
}

run "all_capabilities_keep_dockers_wildcard" {
  command = plan

  variables {
    cap_drop = ["ALL"]
    cap_add  = ["NET_BIND_SERVICE"]
  }

  assert {
    condition = alltrue([
      for capabilities in [
        one(docker_container.web.capabilities),
        one(docker_container.beat.capabilities),
        one(docker_container.workers["radio"].capabilities),
      ] : capabilities.drop == toset(["ALL"])
    ])
    error_message = "Docker accepts ALL as the wildcard, and rejects CAP_ALL."
  }

  assert {
    condition     = one(docker_container.web.capabilities).add == toset(["CAP_NET_BIND_SERVICE"])
    error_message = "Every other capability reaches Docker with its CAP_ prefix."
  }

  assert {
    condition = one(docker_container.workers["radio"].capabilities).add == toset([
      "CAP_NET_ADMIN", "CAP_NET_BIND_SERVICE",
    ])
    error_message = "A worker gets its own capabilities on top of the module's."
  }
}

run "worker_all_capabilities_keep_dockers_wildcard" {
  command = plan

  variables {
    workers = {
      radio = { name = "radio", queues = ["radio"], cap_add = ["ALL"] }
    }
  }

  assert {
    condition     = one(docker_container.workers["radio"].capabilities).add == toset(["ALL"])
    error_message = "A worker's ALL reaches Docker as the wildcard, and not as CAP_ALL."
  }
}
