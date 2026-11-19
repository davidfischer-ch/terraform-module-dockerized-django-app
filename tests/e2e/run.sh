#!/usr/bin/env sh

# Build the Django project of image/, apply the module against the local Docker daemon, invoke its
# actions, check what they did, then destroy everything. Runs as root: the module creates and
# chowns its directories. The Docker daemon must see the data directory at the same path,
# settings.env included: set E2E_DATA_DIRECTORY to a directory both share when Terraform runs in a
# container of its own. E2E_IMAGE is the Python image the project is built on.
#
#   E2E_IMAGE=python:3.13.9-slim sh tests/e2e/run.sh

set -eu

# The data directory: a fresh temporary one, or the one E2E_DATA_DIRECTORY names, absent or empty.
# The cleanup removes only what this run created.
if [ -n "${E2E_DATA_DIRECTORY:-}" ]; then
  DATA_DIRECTORY="${E2E_DATA_DIRECTORY}"
  case "${DATA_DIRECTORY}" in
    /*) ;;
    *)
      echo "FAILED: E2E_DATA_DIRECTORY must be an absolute path" >&2
      exit 1
      ;;
  esac
  if [ -e "${DATA_DIRECTORY}" ] || [ -L "${DATA_DIRECTORY}" ]; then
    if [ -L "${DATA_DIRECTORY}" ] || [ ! -d "${DATA_DIRECTORY}" ] \
      || [ -n "$(ls -A "${DATA_DIRECTORY}")" ]; then
      echo "FAILED: E2E_DATA_DIRECTORY ${DATA_DIRECTORY} is not an empty directory" >&2
      exit 1
    fi
    DATA_DIRECTORY_CREATED=false
  else
    mkdir "${DATA_DIRECTORY}"
    DATA_DIRECTORY_CREATED=true
  fi
else
  DATA_DIRECTORY=$(mktemp -d)
  DATA_DIRECTORY_CREATED=true
fi

cd "$(dirname "$0")"

WEB=django-app-e2e-web
IMAGE=django-app-e2e:latest
APP_UID="${E2E_APP_UID:-1000}"

tf() {
  terraform "$@" -input=false -no-color \
    -var "image=${IMAGE}" -var "app_uid=${APP_UID}" -var "data_directory=${DATA_DIRECTORY}"
}

invoke() {
  echo "==> action ${1}"
  if ! output=$(tf apply -auto-approve "-invoke=module.app.action.docker_exec.${1}" 2>&1); then
    echo "${output}" >&2
    echo "FAILED: action ${1}" >&2
    exit 1
  fi
}

expect() {
  if [ "$2" != "$3" ]; then
    echo "FAILED: ${1}: expected ${3}, got ${2}" >&2
    exit 1
  fi
  echo "ok: ${1}"
}

# The HTTP status of a page of the web container, requested by its hostname.
status_of() {
  docker exec "${WEB}" python -c "
import sys, urllib.error, urllib.request
try:
    print(urllib.request.urlopen('http://${WEB}:8000${1}').status)
except urllib.error.HTTPError as error:
    print(error.code)
except OSError:
    print('unreachable')
"
}

# The bind mounts live on the daemon's filesystem, which is not this one under Docker-in-Docker:
# remove them through the daemon too.
cleanup() {
  tf destroy -auto-approve > /dev/null || true
  docker run --rm --entrypoint rm -v "${DATA_DIRECTORY}:/e2e" "${IMAGE}" \
    -rf /e2e/config /e2e/media /e2e/protected /e2e/static /e2e/workers || true
  docker image rm "${IMAGE}" > /dev/null 2>&1 || true
  [ "${DATA_DIRECTORY_CREATED}" = false ] || rm -rf "${DATA_DIRECTORY}"
}
trap cleanup EXIT

waited=0
until docker info > /dev/null 2>&1; do
  waited=$((waited + 1))
  if [ "${waited}" -ge 300 ]; then
    echo "FAILED: no Docker daemon reachable within 300 seconds" >&2
    exit 1
  fi
  sleep 1
done

docker build --quiet --build-arg "BASE=${E2E_IMAGE}" --tag "${IMAGE}" image > /dev/null
terraform init -input=false -no-color > /dev/null
tf apply -auto-approve > /dev/null

waited=0
until [ "$(status_of /admin/login/)" != unreachable ]; do
  waited=$((waited + 1))
  if [ "${waited}" -ge 60 ]; then
    echo "FAILED: the web container served nothing within 60 seconds" >&2
    exit 1
  fi
  sleep 1
done

expect 'settings.env is readable by app_uid alone' \
  "$(docker exec "${WEB}" stat -c '%a %u' /home/app/src/e2e/.env)" "600 ${APP_UID}"

status=0
docker exec "${WEB}" python manage.py migrate --check > /dev/null 2>&1 || status=$?
expect 'migrations are pending before migrate' "${status}" 1
invoke migrate
status=0
docker exec "${WEB}" python manage.py migrate --check > /dev/null 2>&1 || status=$?
expect 'migrate applies every migration' "${status}" 0
expect 'the database is written as app_uid' \
  "$(docker exec "${WEB}" stat -c %u /data/protected/e2e.sqlite3)" "${APP_UID}"
expect 'the admin login page is served' "$(status_of /admin/login/)" 200

invoke collectstatic
expect 'collectstatic writes the static files as app_uid' \
  "$(docker exec "${WEB}" stat -c %u /data/static/admin/css/base.css)" "${APP_UID}"

status=0
plan=$(tf plan -detailed-exitcode 2>&1) || status=$?
[ "${status}" = 0 ] || echo "${plan}" >&2
expect 'the actions leave the plan clean' "${status}" 0

# Last, since a container stopped by hand leaves the state out of step with the configuration.
docker stop "${WEB}" > /dev/null
if tf apply -auto-approve -invoke=module.app.action.docker_exec.migrate > /dev/null 2>&1; then
  echo 'FAILED: migrate succeeded on a stopped container' >&2
  exit 1
fi
echo 'ok: an action fails on a stopped container'
