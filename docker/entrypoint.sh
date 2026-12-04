#!/bin/sh
# Development entrypoint: the source is mounted at /app.
set -e
cd /app

if [ ! -f .env ]; then
    cp .env.example .env
fi
if ! grep -q '^APP_KEY=..*' .env; then
    bash ./cobtisan key:generate
fi

bash ./cobtisan build
bash ./cobtisan migrate --seed

# The Cobtane master becomes PID 1, so docker stop's SIGTERM drains it.
exec ./build/index
