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

run "keeps_the_settings_from_other_accounts" {
  command = plan

  assert {
    condition     = local_file.settings.file_permission == "0600"
    error_message = "settings.env holds the secrets: only its owner may read it."
  }
}

run "quotes_a_value_holding_quotes_and_backslashes" {
  command = plan

  variables {
    site_name = "My \"Best\" App \\ Co"
  }

  assert {
    condition = strcontains(
      local_file.settings.content, "COMMON_SITE_NAME=\"My \\\"Best\\\" App \\\\ Co\"\n"
    )
    error_message = "A double quote or a backslash in a value must be escaped in settings.env."
  }
}

run "settings_file_follows_its_owner" {
  command = plan

  variables {
    app_uid = 1234
    app_gid = 5678
  }

  assert {
    condition     = contains(terraform_data.settings_owner.triggers_replace, "1234:5678")
    error_message = "A changed app_uid or app_gid must chown settings.env again."
  }
}
