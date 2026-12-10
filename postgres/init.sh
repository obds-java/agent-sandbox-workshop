#!/bin/sh
set -eu

psql --set=ON_ERROR_STOP=1 --username postgres --dbname postgres \
    --set=litellm_password="$LITELLM_DB_PASSWORD" \
    --set=orchestrator_password="$ORCHESTRATOR_DB_PASSWORD" <<'SQL'
CREATE USER litellm WITH PASSWORD :'litellm_password';
CREATE DATABASE litellm OWNER litellm;
CREATE USER bug_orchestrator WITH PASSWORD :'orchestrator_password';
CREATE DATABASE bug_orchestrator OWNER bug_orchestrator;
SQL
