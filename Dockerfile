# Targets:
#   dev         the GnuCOBOL toolchain; docker compose mounts the source
#               into it and cobtisan compiles on start
#   production  the compiled application on a runtime without the
#               compiler, running as an unprivileged user
FROM debian:bookworm-slim AS toolchain

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      gnucobol gcc libc6-dev curl apache2-utils ca-certificates \
 && rm -rf /var/lib/apt/lists/*

ENV COB_LIBRARY_PATH=/app/build \
    LARAVEL_COBOL_CONTAINER=1

WORKDIR /app
EXPOSE 8000


FROM toolchain AS dev

CMD ["sh", "/app/docker/entrypoint.sh"]


FROM toolchain AS build

COPY . /app
RUN rm -rf build \
 && bash ./cobtisan lint \
 && bash ./cobtisan build


FROM debian:bookworm-slim AS production

RUN apt-get update \
 && apt-get install -y --no-install-recommends libcob4 \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10001 --home-dir /app --no-create-home cobol

COPY --from=build /usr/bin/cobcrun /usr/bin/cobcrun

WORKDIR /app
COPY --from=build /app/build ./build
COPY cobtisan .env.example ./
COPY database ./database
COPY resources ./resources
COPY docker/entrypoint.production.sh ./docker/

RUN mkdir -p database/data storage/logs storage/framework \
 && chown -R cobol:cobol database/data storage

ENV APP_ENV=production \
    COB_LIBRARY_PATH=/app/build \
    LARAVEL_COBOL_CONTAINER=1

USER cobol
EXPOSE 8000
VOLUME ["/app/database/data"]

CMD ["sh", "/app/docker/entrypoint.production.sh"]
