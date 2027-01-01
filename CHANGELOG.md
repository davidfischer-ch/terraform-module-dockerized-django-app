# Changelog


## Release v1.3.9 (2027-01-01)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-app/compare/1.3.8...1.3.9

### Fix and enhancements

Containers:

* Keep a disabled container stopped when Docker restarts: its restart policy is `always` when
  `enabled`, `no` otherwise

Docs:

* Describe `enabled` as running the container or keeping it stopped
* Point the README and the examples at this release


## Release v1.3.8 (2026-12-30)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-app/compare/1.3.7...1.3.8

### Features

Workers:

* Add the opt-in `cpus` and `memory` of each worker, hard limits of its container, `memory` in MB
  with no swap beyond it

### Fix and enhancements

CI:

* Test the module with the newest providers and with the minimums of `versions.tf`, both read from
  it at run time


## Release v1.3.7 (2026-11-19)

Diff: https://github.com/davidfischer-ch/terraform-module-dockerized-django-app/compare/1.3.6...1.3.7

### Features

Actions:

* Add `migrate` and `collectstatic` actions, running `manage.py` in the web container as the containers' user

Web:

* Add the `web.forwarded_allow_ips` input, the peers whose `X-Forwarded-For` and `X-Forwarded-Proto` Uvicorn trusts
    * By default the subnets of `network_id`, read at plan time through a `docker_network` data source: Django sees the client's address and scheme

CI:

* Add CI: formatting, validation and the tests, in the GitHub workflow (with the newest providers and their minimums) and in the GitLab pipeline
* Add an end-to-end test of the module and its actions against a real Docker daemon, on a Django project built on Python 3.13

### Fix and enhancements

Settings:

* Make `settings.env` readable by the containers' user alone (`0600`), its values escaped

Containers:

* Pass `ALL` in `cap_add` and `cap_drop`, and in each worker's `cap_add`, to Docker as its wildcard instead of `CAP_ALL`
* Hand the data directories over again, recursively, when `app_uid` or `app_gid` changes, whatever their paths hold
    * The first apply after the upgrade runs `chown -R` over media, protected, static and workers
* Stop every plan from updating beat's healthcheck in place
* The web, beat and worker containers are replaced once on upgrade

Requirements:

* Require Terraform 1.17
* Require the Docker provider 4.7.0

Docs:

* Document `ALL` in `cap_add` and `cap_drop`
* Point the README at this release


## Release v1.3.6 (2026-11-14)

### Fix and enhancements

Workers:

* Run each worker under an init as PID 1, which reaps the processes its tasks orphan

## Release v1.3.5 (2026-10-25)

### Features

Beat:

* Add `heartbeat` to the `beat` variable
    * Healthcheck beat on the age of a file in the workers directory, `heartbeat` by default
    * Label beat `autoheal=true` for autoheal to restart it once the file goes stale
    * Configure the staleness with `max_age`, 300 seconds by default and at least 120

### Fix and enhancements

Docs:

* Describe the `web`, `beat` and `workers` settings in their own README sections, out of the variables table

## Release v1.3.4 (2026-09-04)

### Features

* Add `security_opt` to the `workers` variable, letting one worker name the confinement it needs
  without relaxing it for the whole stack

## Release v1.3.3 (2026-09-04)

### Features

* Add `cap_add` and `extra_volumes` to the `workers` variable, granted to one worker rather than to
  every container of the stack

## Release v1.3.2 (2026-05-01)

### Features

* Add `extra_volumes` variable to mount additional volumes in the web, beat and worker containers

## Release v1.3.1 (2026-03-21)

### Fix and enhancements

* Replace local-exec provisioners with a terraform_data resource for directory management

## Release v1.3.0 (2026-03-20)

### Minor compatibility breaks

* Remove variable `compress_enabled`
* Remove variable `compress_offline`
* Remove variable `debug_toolbar_template_profiler`

### Migrations

* Declare `COMPRESS_ENABLED` (...) environment variables in `settings` if required

## Release v1.2.0 (2026-03-14)

### Minor compatibility breaks

* Remove the `CAP_` prefix from `cap_add` and `cap_drop` values — the module now adds it automatically when calling the Docker provider

### Fix and enhancements

* Add validation of `cap_add` and `cap_drop` against the exhaustive list of Linux capabilities
* Reorder variables to be consistent

## Release v1.1.1 (2026-03-13)

### Fix and enhancements

* Add `broker_index` (default `0`) and `cache_index` (default `1`) missing defaults
* Set `enabled` default to `true`
* Refine variable descriptions, validators, and attribute ordering
* Remove redundant default values from examples and README

## Release v1.1.0 (2026-03-13)

### Breaking changes

* Replace `data_owner` by `app_uid`, `app_gid` with the same default values of `1001`

### Fix and enhancements

* Add `# Process` section: `app_uid`, `app_gid`, `privileged`, `cap_add`, `cap_drop`
  variables wired into all containers (web, beat, workers) via `user`, `privileged`,
  and a dynamic `capabilities` block
* Rewrite README with usage example, data layout, variables/outputs tables, requirements

## Release v1.0.1 (2025-08-23)

### Fix and enhancements

* Set network mode to bridge to prevent infinite recreate loop

## Release v1.0.0 (2025-01-20)

Initial release
