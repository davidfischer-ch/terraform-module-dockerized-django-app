# The module against a real Docker daemon, driven by run.sh, with the Django project of image/.
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = ">= 4.7.0"
    }
  }
}

variable "app_uid" {
  type    = number
  default = 1000
}

variable "data_directory" {
  type = string
}

variable "image" {
  type = string
}

data "docker_image" "app" {
  name = var.image
}

resource "docker_network" "e2e" {
  name = "django-app-e2e"
}

module "app" {
  source = "../.."

  identifier     = "django-app-e2e"
  image_id       = data.docker_image.app.id
  network_id     = docker_network.e2e.name
  app_uid        = var.app_uid
  app_gid        = var.app_uid
  data_directory = var.data_directory

  project_name         = "e2e"
  site_name            = "E2E"
  admin_name           = "Admin"
  admin_email          = "admin@example.com"
  csrf_trusted_origins = ["http://django-app-e2e-web:8000"]
  domains              = ["django-app-e2e-web"]
  default_from_email   = "noreply@example.com"
  email_subject_prefix = "[E2E] "

  # No broker runs: beat idles without a schedule, and no worker is declared.
  broker_host     = "django-app-e2e-broker"
  broker_password = "an-e2e-password"
  cache_host      = "django-app-e2e-broker"
  cache_password  = "an-e2e-password"

  # The project's settings read DATABASE_NAME as an SQLite file in the protected directory.
  database_host     = "unused"
  database_name     = "/data/protected/e2e.sqlite3"
  database_user     = "unused"
  database_password = "unused"

  web     = {}
  beat    = {}
  workers = {}

  depends_on = [docker_network.e2e]
}
