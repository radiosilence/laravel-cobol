#!/bin/sh
# Production entrypoint: run pending migrations, then hand PID 1 to the
# Cobtane master so that docker stop's SIGTERM drains the workers.
set -e
cd /app

if [ -z "${APP_KEY:-}" ] && ! grep -q '^APP_KEY=..*' .env 2>/dev/null; then
    echo "APP_KEY is not set. Generate one with: ./cobtisan key:generate --show" >&2
    exit 1
fi

bash ./cobtisan migrate
exec ./build/index
