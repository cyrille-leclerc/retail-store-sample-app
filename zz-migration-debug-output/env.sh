# Variables used to render the Compose files of the dry run (placeholders for the secrets).
export DD_API_KEY='<DD_API_KEY>'
export DB_PASSWORD='<DB_PASSWORD>'
export DD_SITE=datadoghq.eu
export DD_ENV=retail-dryrun
export DD_HOSTNAME=lima-rancher-desktop
export APP_VERSION=1.6.3
# docker compose --env-file /dev/null -f src/app/docker-compose.yml -f src/app/compose.override.yaml \
#   -f src/app/docker-compose.tracing.yml config
