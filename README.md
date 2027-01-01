# Django App Terraform Module (Dockerized)

Manage a standardized Django application's Web and Celery components.

* Runs in bridge networking mode
* Creates a web container (Uvicorn ASGI), a Celery beat scheduler, and Celery workers
  (via `for_each`)
* Runs each worker under an init as PID 1, which reaps the processes its tasks leave behind
* Parameters passed as environment variables stored in a `.env` file, readable by the containers'
  user alone
* Generates a random `SECRET_KEY` automatically
* Supports email backends, and debug toolbar


## Usage

See
[django-stack examples](https://github.com/davidfischer-ch/terraform-module-dockerized-django-stack/tree/main/examples)
for a complete working configuration.

```hcl
module "app" {
  source = "git::https://github.com/davidfischer-ch/terraform-module-dockerized-django-app.git?ref=1.3.8"

  identifier     = "my-app"
  image_id       = docker_image.app.image_id
  data_directory = "/data/my-app/app"

  # Networking

  hosts      = { "myserver" = "10.0.0.1" }
  network_id = docker_network.app.id

  # Django Application

  project_name         = "MyProject"
  site_name            = "My Application"
  admin_name           = "Admin User"
  admin_email          = "admin@example.com"
  csrf_trusted_origins = ["https://my-app.example.com"]
  default_from_email   = "noreply@example.com"
  domains              = ["my-app.example.com"]
  email_subject_prefix = "[My App] "

  # Broker & Cache (Redis)

  broker_host     = module.broker.host
  broker_port     = module.broker.port
  broker_index    = 0
  broker_password = module.broker.password

  cache_host     = module.broker.host
  cache_port     = module.broker.port
  cache_index    = 1
  cache_password = module.broker.password

  # Database (PostgreSQL)

  database_host     = module.database.host
  database_port     = module.database.port
  database_name     = module.database.name
  database_user     = module.database.user
  database_password = module.database.password

  # Containers

  web = {
    concurrency = 4
    log_level   = "info"
  }

  beat = {
    log_level = "info"
  }

  workers = {
    default = {
      name      = "default"
      queues    = ["default"]
      log_level = "info"
    }
    # A worker whose tasks drive hardware takes what it needs alone, rather than the stack taking
    # it on every container. Bluetooth over BlueZ needs the system bus and NET_ADMIN; the directory
    # is mounted rather than the socket, because BlueZ re-creates the socket and a bind to the file
    # itself survives that as a stale inode.
    domotic = {
      name          = "domotic"
      queues        = ["domotic"]
      log_level     = "info"
      extra_options = ["--concurrency", "1"]
      cap_add       = ["NET_ADMIN"]

      # `docker-default` mediates D-Bus while carrying no D-Bus rule, which denies every message:
      # the socket connects and the first method call is refused. A profile of your own, or
      # `apparmor=unconfined` if you are willing to drop the confinement entirely.
      security_opt = ["apparmor=docker-estate-domotic"]

      extra_volumes = {
        dbus = {
          container_path = "/run/dbus"
          host_path      = "/run/dbus"
          read_only      = false
        }
      }
    }
  }
}
```


## Data layout

All persistent data lives under `data_directory`:

```
data_directory/
├── config/     # Generated settings.env, mode 0600, owned by app_uid:app_gid
├── media/      # User-uploaded media files
├── protected/  # Protected files (served via X-Accel-Redirect)
├── static/     # Collected static files
└── workers/    # Celery beat and worker state databases
```


## Variables

| Name | Type | Default | Description |
|------|------|---------|-------------|
| `identifier` | `string` | — | Unique name for resources (must match `^[a-z]+(-[a-z0-9]+)*$`). |
| `enabled` | `bool` | `true` | Run the containers, restarted by Docker, or keep them stopped. |
| `image_id` | `string` | — | Django application Docker image's ID (custom image). |
| `app_uid` | `number` | `1001` | UID of the user running the containers and owning the data directories. |
| `app_gid` | `number` | `1001` | GID of the user running the containers and owning the data directories. |
| `privileged` | `bool` | `false` | Run the containers in privileged mode. |
| `cap_add` | `set(string)` | `[]` | Linux capabilities to add to the containers, `ALL` for every one. |
| `cap_drop` | `set(string)` | `[]` | Linux capabilities to drop from the containers, `ALL` for every one. |
| `hosts` | `map(string)` | `{}` | Extra `/etc/hosts` entries for the containers. |
| `network_id` | `string` | — | Docker network to attach to. |
| `port` | `number` | `8000` | Web port (changing not yet implemented). |
| `data_directory` | `string` | — | Host path for persistent volumes. |
| `project_name` | `string` | — | Django project directory name. |
| `site_name` | `string` | — | Django site display name. |
| `settings` | `map(string)` | `{}` | Additional environment variables. |
| `admin_name` | `string` | — | Admin display name. |
| `admin_email` | `string` | — | Admin email address. |
| `admin_url` | `string` | `"admin"` | Admin URL prefix. |
| `csrf_trusted_origins` | `list(string)` | — | CSRF trusted origins. |
| `debug` | `bool` | `false` | Enable Django debug mode. |
| `debug_toolbar` | `bool` | `false` | Enable Django Debug Toolbar. |
| `default_from_email` | `string` | — | Default sender email. |
| `domains` | `list(string)` | — | Allowed domains (ALLOWED_HOSTS). |
| `email_backend` | `string` | `"django.core.mail.backends.dummy.EmailBackend"` | Email backend class. |
| `email_file_path` | `string` | `""` | File path for file-based email backend. |
| `email_host` | `string` | `""` | SMTP host. |
| `email_host_password` | `string` | `""` | SMTP password (sensitive). |
| `email_host_user` | `string` | `""` | SMTP username. |
| `email_port` | `number` | `465` | SMTP port. |
| `email_subject_prefix` | `string` | — | Email subject prefix. |
| `email_use_ssl` | `bool` | `true` | Use SSL for SMTP. |
| `email_use_tls` | `bool` | `false` | Use TLS for SMTP. |
| `managers` | `list(string)` | `[]` | Django MANAGERS setting. |
| `broker_host` | `string` | — | Redis broker hostname. |
| `broker_port` | `number` | `6379` | Redis broker port. |
| `broker_index` | `number` | `0` | Redis broker database index. |
| `broker_password` | `string` | — | Redis broker password (sensitive). |
| `cache_host` | `string` | — | Redis cache hostname. |
| `cache_port` | `number` | `6379` | Redis cache port. |
| `cache_index` | `number` | `1` | Redis cache database index. |
| `cache_password` | `string` | — | Redis cache password (sensitive). |
| `database_host` | `string` | — | PostgreSQL hostname. |
| `database_port` | `number` | `5432` | PostgreSQL port. |
| `database_name` | `string` | — | PostgreSQL database name. |
| `database_user` | `string` | — | PostgreSQL user. |
| `database_password` | `string` | — | PostgreSQL password (sensitive). |
| `web` | `object` | — | Web engine settings, see [Web](#web). |
| `beat` | `object` | — | Celery beat settings, see [Beat](#beat). |
| `workers` | `map(object)` | — | Celery workers settings, see [Workers](#workers). |

### Web

* `concurrency`: the number of Uvicorn workers, 1 by default.
* `log_level`: one of `critical`, `error`, `warning`, `info` (the default), `debug`, `trace`.
* `forwarded_allow_ips`: the addresses or networks whose `X-Forwarded-For` and `X-Forwarded-Proto`
  Uvicorn trusts, by default the subnets of `network_id`, where the reverse proxy reaches the web
  container.

### Beat

* `log_level`: one of `debug`, `info` (the default), `warning`, `error`, `critical`, `fatal`.
* `extra_options`: passed to `celery beat` as they are.
* `heartbeat`: optional. With it, beat gets a healthcheck on the age of a file in the workers
  directory, and the `autoheal=true` label for autoheal to restart it once the file goes stale. The
  application schedules a task that touches the file every minute.
    * `file`: the file's name in the workers directory, `heartbeat` by default.
    * `max_age`: in seconds, 300 by default and at least 120.

### Workers

A map of workers, each with:

* `name` and `queues`: the worker's name and the queues it consumes.
* `log_level`: one of `debug`, `info` (the default), `warning`, `error`, `critical`, `fatal`.
* `extra_options`: passed to `celery worker` as they are.
* `cap_add`, `security_opt` and `extra_volumes`: granted to that worker alone, on top of the
  stack-wide `cap_add` and `extra_volumes`. `security_opt` is `docker run --security-opt` verbatim.
* `cpus` and `memory`: hard limits of that worker's container, null for none. `cpus` is
  `docker run --cpus`, from 0.01, and `memory` is in MB, with no swap beyond it. At the memory
  limit the kernel kills the container's largest process: the task it runs fails, and a killed
  celery master restarts the container.


## Outputs

| Name | Description |
|------|-------------|
| `media_directory` | Host path to media directory. |
| `protected_directory` | Host path to protected directory. |
| `static_directory` | Host path to static directory. |
| `host` | Web container hostname. |
| `port` | Web port. |


## Requirements

* Terraform >= 1.17
* [kreuzwerker/docker](https://github.com/kreuzwerker/terraform-provider-docker) >= 4.7.0
* [hashicorp/local](https://github.com/hashicorp/terraform-provider-local) >= 2.4.1
* [hashicorp/random](https://github.com/hashicorp/terraform-provider-random) >= 3.6.0


## Tests

```bash
terraform init -backend=false
terraform test
```

The tests plan the module with mocked providers (Terraform >= 1.17, the module's own floor). They
assert what the module renders: the settings file, the containers' arguments, the directories'
triggers. They do not run Docker, the `chown` provisioners, nor the application reading its
settings. They run on every push, in the GitHub workflow (with the newest providers and with their
minimums) and in the GitLab pipeline.

`tests/e2e/run.sh` builds the Django project of `tests/e2e/image`, applies the module against a real
Docker daemon, checks the owner and mode of `settings.env`, invokes both actions and checks what
they wrote, then destroys everything. The GitHub workflow and the GitLab pipeline run it on Python
3.13; locally, as root, `E2E_IMAGE` naming the Python image the project is built on:

```bash
E2E_IMAGE=python:3.13.9-slim sh tests/e2e/run.sh
```

The Docker daemon must see the data directory at the same path, `settings.env` included: set
`E2E_DATA_DIRECTORY` to a directory on a filesystem both share when Terraform runs in a container
of its own.


## Actions

On-demand operations on the application. Each runs `manage.py` in the web container, as the
containers' user, only when invoked, never during an ordinary `apply`, and leaves nothing in the
state:

```bash
terraform apply -invoke='module.app.action.docker_exec.<action>'
```

Replace `module.app` with the module's address.

| Action          | What it does                                              | When                     |
|-----------------|-----------------------------------------------------------|--------------------------|
| `migrate`       | `manage.py migrate`: the pending migrations applied       | After deploying an image |
| `collectstatic` | `manage.py collectstatic`: into `{data_directory}/static` | After deploying an image |
