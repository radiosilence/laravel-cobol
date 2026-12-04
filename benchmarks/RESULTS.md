# Benchmark: Laravel for COBOL vs. Laravel (PHP)

Run on 2026-12-04 21:47 UTC with `./cobtisan benchmark`.

Both apps run in Docker on the same machine. Each is limited to **1 vCPU and 1 GB RAM**, roughly a $5 VPS. Load comes from ApacheBench in a third container: 10 seconds per run, 10 concurrent, after 200 warm-up requests, once opening a connection per request and once with keep-alive.

| Stack | Endpoint | Connections | Requests/sec | Mean latency | p99 | Errors |
| ----- | -------- | ----------- | -----------: | -----------: | --: | -----: |
| Laravel for COBOL | `GET /users/1` | new per request | **11633.26** | 0.860 ms | 1 ms | 0 |
| Laravel (PHP) | `GET /users/1` | new per request | **110.52** | 90.478 ms | 1160 ms | 0 |
| Laravel for COBOL | `GET /api/users/1` | new per request | **16012.74** | 0.625 ms | 1 ms | 0 |
| Laravel (PHP) | `GET /api/users/1` | new per request | **121.38** | 82.388 ms | 1051 ms | 0 |
| Laravel for COBOL | `GET /users/1` | keep-alive | **13240.82** | 0.755 ms | 1 ms | 0 |
| Laravel (PHP) | `GET /users/1` | keep-alive | **117.17** | 85.349 ms | 1097 ms | 0 |
| Laravel for COBOL | `GET /api/users/1` | keep-alive | **18717.66** | 0.534 ms | 1 ms | 0 |
| Laravel (PHP) | `GET /api/users/1` | keep-alive | **114.00** | 87.719 ms | 1113 ms | 0 |

| | Laravel for COBOL | Laravel (PHP) |
| - | - | - |
| Stack | GnuCOBOL 3.1, Cobtane (the epoll HTTP/1.1 server in `framework/src/Server`, one worker per CPU), indexed files | PHP 8.3, Apache mod_php (prefork), opcache, SQLite |
| Lines of code for `/users/{id}` | 185 (USER-CONTROLLER.cbl) | 1 (routes/web.php) |

Laravel for COBOL runs the `production` image from the root `Dockerfile`, with `APP_ENV=production` and so with its templates cached. Laravel is a stock `laravel/laravel` install in production mode: opcache on, config, routes and views cached, no dev dependencies, out-of-the-box SQLite and database sessions. See `benchmarks/laravel/`.

Results depend on the machine. Run it yourself before quoting them.
