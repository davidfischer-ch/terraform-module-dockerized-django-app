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
  workers              = {}
}

run "outputs_describe_the_application" {
  command = plan

  assert {
    condition     = output.host == "app-web" && output.port == 8000
    error_message = "`host` and `port` must be the web container's hostname and HTTP port."
  }

  assert {
    condition = (
      output.media_directory == "/data/app/app/media" &&
      output.protected_directory == "/data/app/app/protected" &&
      output.static_directory == "/data/app/app/static"
    )
    error_message = "The directory outputs must be the host paths under `data_directory`."
  }
}
