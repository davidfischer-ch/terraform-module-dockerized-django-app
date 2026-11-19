mock_provider "docker" {
  override_during = plan

  mock_data "docker_network" {
    defaults = {
      ipam_config = [{
        aux_address = {}
        gateway     = "172.18.0.1"
        ip_range    = ""
        subnet      = "172.18.0.0/16"
      }]
    }
  }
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

run "trusts_the_forwarded_headers_of_the_reverse_proxy" {
  command = plan

  # Uvicorn trusts X-Forwarded-* from 127.0.0.1 alone by default, never the address of the reverse
  # proxy's container.
  assert {
    condition     = contains(docker_container.web.entrypoint, "--forwarded-allow-ips")
    error_message = "The web container must name the peers whose X-Forwarded-* headers it trusts."
  }
}

run "trusts_the_network_of_the_reverse_proxy_by_default" {
  command = plan

  assert {
    condition = (
      docker_container.web.entrypoint[
        index(docker_container.web.entrypoint, "--forwarded-allow-ips") + 1
      ] == "172.18.0.0/16"
    )
    error_message = "By default the web container must trust the subnet of its network alone."
  }
}

run "trusts_the_peers_the_caller_names" {
  command = plan

  variables {
    web = { forwarded_allow_ips = ["172.18.0.5", "10.0.0.0/8"] }
  }

  assert {
    condition = (
      docker_container.web.entrypoint[
        index(docker_container.web.entrypoint, "--forwarded-allow-ips") + 1
      ] == "172.18.0.5,10.0.0.0/8"
    )
    error_message = "The web container must trust the peers `web.forwarded_allow_ips` names."
  }
}
