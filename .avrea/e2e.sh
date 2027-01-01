#!/usr/bin/env bash
# Runs the backend's HTTP test scripts against the docker-compose.yml development stack.
set -euo pipefail
cd "$(dirname "$0")/.."

cat > .env <<'ENV'
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres
POSTGRES_DB=insforge
DATABASE_URL=postgresql://postgres:postgres@postgres:5432/insforge
JWT_SECRET=test-secret-key-for-ci-cd-pipeline
ROOT_ADMIN_USERNAME=admin
ROOT_ADMIN_PASSWORD=test-admin-password-for-ci
TEST_API_BASE=http://localhost:7130/api
INSFORGE_DISABLE_WRITE_RATE_LIMIT=1
ENV

step() { echo "--- ${SECONDS}s: $*"; }

AVREA_CACHE_IP=$(getent hosts cache.avrea.com | awk '{ print $1; exit }')
export AVREA_CACHE_IP COMPOSE_FILE=docker-compose.yml:.avrea/compose.yml

step "start the stack"
docker compose --progress quiet up -d

step "install the test scripts' tools in the backend container"
docker compose exec -T insforge apk add --no-cache bash curl jq postgresql-client

step "wait for the backend"
timeout 120 bash -c 'until curl -fs http://localhost:7130/api/health; do sleep 0.5; done'

step "run the tests"
docker compose exec -T insforge npm run test:e2e
step "done"
