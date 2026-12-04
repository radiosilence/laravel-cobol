<div align="center">

<img src="art/logo.svg" alt="Laravel for COBOL" width="620">

### The COBOL framework for ambitious applications.

<p>
<img src="https://img.shields.io/badge/COBOL-since%201959-0a3d91?style=flat-square" alt="COBOL since 1959">
<img src="https://img.shields.io/badge/build-batch%20job%20queued-orange?style=flat-square" alt="Build: batch job queued">
<img src="https://img.shields.io/badge/mainframe-ready-success?style=flat-square" alt="Mainframe ready">
<img src="https://img.shields.io/badge/AI--first-yes-ff2d20?style=flat-square" alt="AI-first">
<img src="https://img.shields.io/badge/understanding-optional-lightgrey?style=flat-square" alt="Understanding: optional">
<img src="https://img.shields.io/badge/license-MIT-blue?style=flat-square" alt="License: MIT">
</p>

**Ship confidently. Understand optionally.**

🌐 **[pihedy.github.io/laravel-cobol](https://pihedy.github.io/laravel-cobol/)**: the website. Press F5 to refresh.

[About](#about-laravel-for-cobol) ·
[Why COBOL?](#why-cobol) ·
[A Taste](#a-taste-of-laravel-for-cobol) ·
[Getting Started](#getting-started) ·
[Deployment](#deployment) ·
[Performance](#performance) ·
[Roadmap](#roadmap) ·
[Contributing](#contributing)

<br><br>

<table>
<tr><th></th><th>Laravel for COBOL</th><th>Laravel (PHP)</th></tr>
<tr><td>Requests / sec</td><td>🏆 <b>11,633</b></td><td>111</td></tr>
<tr><td>p99 latency</td><td>🏆 <b>1 ms</b></td><td>~1,160 ms</td></tr>
<tr><td>Lines of code per endpoint</td><td>🏆 <b>185</b></td><td>1</td></tr>
</table>

<sub>Same $5 VPS budget: 1 vCPU, 1 GB RAM. <a href="#performance">Full benchmark</a> · Run it yourself: <code>./cobtisan benchmark</code></sub>

🧩 **Part of the movement:** Laravel COBOL is proudly listed in<br>
**[Laravel for Laravel Ports](https://github.com/pihedy/laravel-for-laravel-ports)**, the collection of Laravel ports nobody asked for.<br>
<sub>Rust, Go, COBOL, BASIC… and now emoji. Go see the others. 😁</sub>

</div>


---

> [!IMPORTANT]
> **Laravel for COBOL is an unofficial, satirical project.** It is not affiliated with, endorsed by, or connected to Laravel or Laravel Holdings Inc. "Laravel" is used here purely for parody and commentary.

---

## About Laravel for COBOL

Software development is changing. As AI agents become increasingly capable of writing and maintaining application code, the programming language itself is becoming less relevant. Developers no longer need to understand every line of code their applications execute.

Naturally, we asked ourselves: **why stop at Rust or Go?**

Laravel for COBOL is a modern, **AI-first, full-stack web framework** built on over six decades of proven enterprise technology. It brings the expressive developer experience you know and love to a language that has been quietly running the world's money since before the moon landing.

## Why COBOL?

While other programming languages are still establishing their place in enterprise environments, COBOL has been successfully processing critical financial transactions **since 1959**.

We believe that the future of software development deserves a language with a proven past.

By combining Laravel's expressive development philosophy with COBOL's enterprise-grade architecture, we're bringing modern developer experiences to a generation of technology that never asked for them.

|                          | PHP            | COBOL                          |
| ------------------------ | -------------- | ------------------------------ |
| First released           | 1995           | **1959**                       |
| Runs the world's banks   | Occasionally   | **Yes**                        |
| Uppercase keywords       | Optional       | **Mandatory, and proudly so**  |
| Line length              | Unlimited      | **72 columns, as nature intended** |
| Lines of code per route  | ~1             | **~40**                        |
| Context for your AI agent| Limited        | **Abundant**                   |

## Built for the AI era

Historically, COBOL's verbosity has been considered a disadvantage. With modern AI agents, we believe this is no longer a limitation.

In fact, generating **thousands of lines of COBOL instead of hundreds of lines of PHP** provides AI agents with significantly more context to reason about.

> You focus on your ideas.
> Your agent focuses on the implementation.
> Someone else can focus on maintaining it.

## Everything you love about Laravel

Laravel for COBOL aims to deliver the familiar Laravel experience:

- 🛣️ **Expressive routing** — declared in the `PROCEDURE DIVISION`, where it belongs
- 🗄️ **Eloquent ORM** — with native IBM DB2 integration
- 📦 **Enterprise-grade batch processing** — queues are just batch jobs with better marketing
- 🧩 **Dependency injection** — via `CALL ... USING`, the original service container
- 🔐 **Authentication and authorization** — RACF-compatible, naturally
- 🤖 **AI-powered development workflows** — the only way anyone will write this
- 🏢 **First-class mainframe deployment** — z/OS is our Forge
- 🕰️ **Backward compatibility** — with technology older than most developers

## A taste of Laravel for COBOL

### Routing

```cobol
      *> routes/WEB.cbl
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WEB-ROUTES.

       PROCEDURE DIVISION.
           CALL 'ROUTE-GET' USING BY CONTENT '/'
                                  BY CONTENT 'WELCOME-CONTROLLER'
                                  BY CONTENT 'INDEX'.

           CALL 'ROUTE-GET' USING BY CONTENT '/users/{id}'
                                  BY CONTENT 'USER-CONTROLLER'
                                  BY CONTENT 'SHOW'.

           CALL 'ROUTE-POST' USING BY CONTENT '/users'
                                   BY CONTENT 'USER-CONTROLLER'
                                   BY CONTENT 'STORE'.
           GOBACK.
```

Route middleware is fluent, if you squint:

```cobol
      *> routes/API.cbl
           CALL 'ROUTE-GET' USING BY CONTENT '/api/users/{id}'
                                  BY CONTENT 'API-USER-CONTROLLER'
                                  BY CONTENT 'SHOW'.
           CALL 'ROUTE-MIDDLEWARE' USING BY CONTENT 'AUTH'.
```

### Eloquent models

The schema is the copybook, and the copybook is the schema:

```cobol
      *> app/Models/USER-RECORD.cpy
       01  USER-RECORD.
           05  USER-ID                PIC 9(9).
           05  USER-NAME              PIC X(60).
           05  USER-EMAIL             PIC X(120).
           05  USER-CREATED-AT        PIC X(26).
```

```cobol
      *> User::find($id)
           CALL 'USER-MODEL' USING BY CONTENT 'FIND'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD
```

`MODEL-STATUS` is a real VSAM file status: `'00'` is fine, `'23'` is a `ModelNotFoundException`, and `'35'` means you forgot to migrate. The default driver stores data in GnuCOBOL indexed files. The DB2 driver is with an agent.

### Controllers

```cobol
      *> app/Http/Controllers/USER-CONTROLLER.cbl
       PROCEDURE DIVISION USING REQUEST RESPONSE.
      *> PHP has method dispatch. We have EVALUATE.
       DISPATCH.
           EVALUATE REQ-ACTION
               WHEN 'INDEX' PERFORM INDEX-ACTION
               WHEN 'SHOW'  PERFORM SHOW-ACTION
               WHEN 'STORE' PERFORM STORE-ACTION
           END-EVALUATE
           GOBACK.

       SHOW-ACTION.
           CALL 'REQUEST-INPUT' USING REQUEST BY CONTENT 'id'
                                      BY REFERENCE WS-ID-IN
           ...
           CALL 'VIEW-RENDER' USING BY CONTENT 'users.show'
                                    BY REFERENCE VIEW-DATA RESPONSE.
```

> [!TIP]
> The PHP equivalent of the full controller is about fifteen lines long. Ours is 185. We consider this a feature.

### Middleware

Every middleware gets called twice: once `BEFORE` the controller and once `AFTER`, in reverse order. It's an onion, built from a `PERFORM VARYING`.

```cobol
      *> app/Http/Middleware/MAINFRAME-HEADERS.cbl
       PROCEDURE DIVISION USING REQUEST RESPONSE MW-CONTROL.
           IF MW-AFTER
               CALL 'RESPONSE-HEADER' USING RESPONSE
                   BY CONTENT 'X-Powered-By: COBOL-85'
           END-IF
           GOBACK.
```

Built in: `AUTH` (RACF-compatible: send `X-RACF-User: IBMUSER`), `VERIFY-CSRF-TOKEN` (`@csrf` works in Blade) and `MAINFRAME-HEADERS`.

### Blade

```html
<td>{{ USER-NAME }}</td>   <!-- escaped -->
{!! ROWS !!}               <!-- raw -->
@csrf
@livewireScripts           <!-- F3 exit, F7/F8 scroll, F12 cancel -->
```

### Errors

`abort()` is called `ABEND`, and the error page shows a storage dump.

| You did                       | You get                     |
| ----------------------------- | --------------------------- |
| `GET /users/abc`              | `ABEND S0C7` Data exception |
| Route a missing controller    | `ABEND S806` Module not found |
| Forget `@csrf`                | `419` Page expired          |

### Cobtisan

```bash
./cobtisan serve                    # docker compose up
./cobtisan octane:reload            # new workers, old ones drain
./cobtisan route:list
./cobtisan make:controller POST     # 58 lines. You're welcome.
./cobtisan make:middleware LOG-REQUEST
./cobtisan make:model INVOICE -m    # model, copybooks, migration. Cheaper than SAP.
./cobtisan migrate:fresh --seed     # IEFBR14 says hello
./cobtisan test
./cobtisan lint                     # fails past column 72
./cobtisan inspire
./cobtisan about
./cobtisan benchmark                # vs. Laravel (PHP), see Performance
```

## Getting started

### Requirements

| Component            | Supported                                            |
| -------------------- | ---------------------------------------------------- |
| Runtime              | Docker. The image brings GnuCOBOL 3.1                |
| Web server           | None. It is written in COBOL now                     |
| Kernel               | Linux 4.5+ (`epoll` with `EPOLLEXCLUSIVE`)           |
| Compiler             | GnuCOBOL 3.1+ (IBM Enterprise COBOL: planned)        |
| Database             | VSAM-style indexed files. IBM DB2: planned           |
| Operating system     | z/OS, Linux, Windows, "whatever the bank has"        |
| Terminal             | Any. IBM 3270 for the authentic experience           |
| Patience             | Required                                             |

### Installation

You need Docker (with Docker Compose) and Git. You don't need a COBOL compiler: the image includes one. On Windows, run the commands from Git Bash or WSL.

1. Clone the repository:

   ```bash
   git clone https://github.com/<your-org>/laravel-cobol.git my-app
   cd my-app
   ```

2. Optional: if port 8000 is already taken, create `.env` and pick another port:

   ```bash
   cp .env.example .env
   # then edit: APP_PORT=8070
   ```

3. Start the server:

   ```bash
   ./cobtisan serve
   ```

   On first start, the container creates `.env` if it doesn't exist, generates `APP_KEY`, compiles every program, migrates and seeds. The first build takes a minute or two.

4. Open `http://localhost:8000` (or the port you set). The app may also be ready at the next scheduled batch window, whichever comes first.

5. Optional: in a second terminal, check that everything works:

   ```bash
   ./cobtisan test
   ```

To stop the server, press `Ctrl+C` or run `./cobtisan down`. After changing a `.cbl` file, run `./cobtisan build`: it reloads the workers, so you don't need to restart. Templates are read on every request outside production. After editing `.env`, run `./cobtisan octane:reload`.

### How it works

`build/index` is Octane: an HTTP/1.1 server written in COBOL, in `framework/src/Server`. The master process binds the port and forks one worker per CPU. Each worker runs an `epoll` loop over its connections and runs each complete request through the framework inside that loop, as Node runs a handler. There are no threads, because libcob is not thread-safe and `WORKING-STORAGE` belongs to the process. The workers share the listening socket, and the kernel wakes one of them per new connection.

The COBOL calls libc directly (`socket`, `accept4`, `epoll_wait`, `signalfd`) with `CALL ... USING BY VALUE`, so there is no C in the repository. Every other program is compiled into its own module under `build/` and loaded on its first `CALL`, so the controller name in a route really is a dynamic `CALL`. A worker loads the modules when it starts, and that is how reloading works: `cobtisan build` sends the master `SIGHUP`, the master starts workers on the new modules, and the old workers finish their requests and exit.

Programs stay loaded between requests, as Laravel Octane keeps your application in memory. `WORKING-STORAGE` keeps its values from one request to the next, so a controller should set everything it reads; the generated controllers do.

[`docs/OCTANE.md`](docs/OCTANE.md) describes the server in detail: the worker loop, signals, reloading, what it refuses and why, and how COBOL calls libc.

Before Octane, lighttpd started the front controller as a CGI program, one process per request. That is how mainframes ran batch jobs, and it is also why it served about 100 requests a second.

### Directory structure

```
my-app/
├── app/
│   ├── Http/
│   │   ├── Controllers/       # *.cbl
│   │   ├── Middleware/        # *.cbl
│   │   └── KERNEL.cbl         # global middleware
│   └── Models/                # *.cbl and *.cpy copybooks
├── database/
│   ├── migrations/            # allocates the datasets
│   └── seeders/
├── docs/OCTANE.md             # how the HTTP server works
├── framework/                 # what vendor/laravel would be, in COBOL
│   ├── copybooks/             # REQUEST, RESPONSE, ROUTES, VIEW-DATA...
│   └── src/                   # Routing, Http, View, Foundation, Console,
│                              # and Server: the HTTP server
├── public/
│   └── INDEX.cbl              # the front controller: starts Octane
├── resources/
│   └── views/                 # *.blade.html (BMS map support planned)
├── routes/
│   ├── WEB.cbl
│   └── API.cbl
├── storage/logs/SYSOUT.log    # one IEF403I line per request
├── stubs/                     # make:* templates
├── tests/Feature/             # run with ./cobtisan test
└── cobtisan
```

## Deployment

The `production` target of the `Dockerfile` compiles the application and copies it onto a Debian runtime without the compiler, where it runs as an unprivileged user:

```bash
docker build --target production -t my-app .
docker run -p 8000:8000 \
  -e APP_KEY="$(./cobtisan key:generate --show)" \
  -v my-app-data:/app/database/data \
  my-app
```

The container runs pending migrations and then hands PID 1 to Octane. Keep the same `APP_KEY` across deploys, or the CSRF tokens in open forms stop matching. The datasets live in `/app/database/data`, so give it a volume.

`docker stop` sends `SIGTERM`. Octane stops accepting connections, closes idle ones, finishes the requests in flight with `Connection: close`, and exits; anything still running after `OCTANE_SHUTDOWN_TIMEOUT` is killed. The default of 8 seconds fits inside Docker's 10-second grace period. A second `SIGTERM` stops it at once. `SIGHUP` re-reads `.env` and replaces the workers without dropping a connection, which is what `./cobtisan octane:reload` sends.

### Behind a proxy

Octane speaks HTTP/1.0 and HTTP/1.1 in plain text. Put a reverse proxy or load balancer in front of it for TLS and HTTP/2, and point the proxy's health check at `GET /up`, which answers 200 once a worker has booted the application. Octane refuses requests whose length is ambiguous (`Content-Length` and `Transfer-Encoding` together, two different lengths, folded header lines), so it cannot disagree with a proxy about where one request ends and the next begins.

### Configuration

These are read from the environment, then from `.env`, when the server starts.

| Variable                   | Default        | Meaning |
| -------------------------- | -------------- | ------- |
| `OCTANE_HOST`              | `0.0.0.0`      | IPv4 address to listen on |
| `OCTANE_PORT`              | `8000`         | Port to listen on |
| `OCTANE_WORKERS`           | one per CPU    | Worker processes, at most 64. The CPU count respects the container's CPU limit |
| `OCTANE_MAX_CONNECTIONS`   | `1024`         | Open connections per worker, at most 4096. Beyond it, new connections get 503 |
| `OCTANE_MAX_REQUESTS`      | `0`            | Replace a worker after this many requests; `0` never does |
| `OCTANE_KEEPALIVE_TIMEOUT` | `5`            | Seconds an idle keep-alive connection stays open |
| `OCTANE_REQUEST_TIMEOUT`   | `10`           | Seconds to receive a whole request, or to write a response, before 408 or closing |
| `OCTANE_SHUTDOWN_TIMEOUT`  | `8`            | Seconds to finish requests in flight after `SIGTERM` |

With `APP_ENV=production`, the production image's default, each worker reads a template once and keeps it, as `view:cache` would.

### Limits

Requests are parsed into the `REQUEST` copybook, so they have to fit it. Anything larger is refused before the application sees it.

| Part                          | Limit        | Otherwise |
| ----------------------------- | ------------ | --------- |
| Request line and headers      | 8 KB         | 431 |
| Headers                       | 32, values up to 512 bytes | 431 |
| Path / query string           | 200 / 1000 bytes | 414 |
| Body (`Content-Length` or chunked) | 4000 bytes | 413 |
| Response body                 | 64 000 bytes | truncated by `RES-BODY` |

### Logs

The master and the workers log to standard error in JES2's words (`$HASP373 OCTANE STARTED - INIT 1`). Each request adds an `IEF403I` line to `storage/logs/SYSOUT.log`.

## Performance

Our preliminary benchmarks demonstrate promising results when running a minimal application on **dedicated enterprise mainframe infrastructure**.

| Setup                                          | Requests / sec | Monthly cost   |
| ---------------------------------------------- | -------------- | -------------- |
| Laravel for COBOL on IBM z16                   | Very many      | Please call sales |
| Laravel (PHP) on a $5 shared VPS               | See below      | $5             |

Since the mainframe is still with sales, we did the next best thing: we gave both frameworks the same **$5 VPS budget** (1 vCPU, 1 GB RAM, in Docker) and the same two endpoints. Laravel is a stock install in production mode: opcache on, everything cached. Laravel for COBOL runs its production image, with one Octane worker for the one vCPU.

| Endpoint                         | Laravel for COBOL | Laravel (PHP) |
| -------------------------------- | ----------------: | ------------: |
| `GET /users/1`                   | **11,633 req/s**  | 111 req/s     |
| `GET /api/users/1`               | **16,013 req/s**  | 121 req/s     |
| `GET /users/1`, keep-alive       | **13,241 req/s**  | 117 req/s     |
| `GET /api/users/1`, keep-alive   | **18,718 req/s**  | 114 req/s     |
| p99 latency                      | **1 ms**          | 1,050–1,160 ms |
| Lines of code                    | 185               | 1             |

<sub>Measured 2026-12-04 on an Apple-silicon Mac in Docker. ApacheBench, 10 concurrent, 10 seconds per run.</sub>

Until Octane, Laravel for COBOL started a new process for every request and served about 100 of them a second, behind PHP. The language did not change; the server did. Laravel here runs under Apache with mod_php, as a stock install does. Laravel Octane on Swoole or FrankenPHP would close some of the gap, and we look forward to the pull request.

Run it yourself with `./cobtisan benchmark`. The setup is in [`benchmarks/`](benchmarks/), and each run writes its numbers to `benchmarks/RESULTS.md`. Results vary by machine and by run.

## Roadmap

Laravel for COBOL is currently in **early development**. While some features are not yet implemented, our AI agents are working hard to close the gap between announced functionality and existing functionality.

| Feature                          | Status                |
| -------------------------------- | --------------------- |
| This README                      | ✅ Shipped            |
| Octane (an `epoll` HTTP/1.1 server in COBOL) | ✅ Shipped |
| Expressive routing               | ✅ Shipped            |
| Middleware                       | ✅ Shipped            |
| Eloquent ORM (VSAM driver)       | ✅ Shipped            |
| Blade templating (`{{ }}`, `@csrf`) | ✅ Shipped         |
| RACF-compatible authentication   | ✅ Shipped, loosely   |
| Eloquent ORM (DB2 driver)        | 🤖 Agent assigned      |
| `@foreach`, `@if`                | 🤖 Agent assigned      |
| `make:model`                     | ✅ Shipped             |
| Queues (as JCL batch jobs)       | 🗓️ Planned             |
| HTTP/2                           | 💭 Under consideration |
| Livewire for 3270 terminals      | ✅ Shipped, press F3   |
| IBM i (AS/400) support           | 🗓️ Next batch window   |
| Livewire for 5250 terminals      | ✅ Shipped, press F5   |
| Understanding the codebase       | 🚫 Not on the roadmap  |

## Agentic development

Laravel for COBOL is designed to be written by AI agents from day one. For the best results:

1. Describe what you want in plain language.
2. Let your agent generate the `IDENTIFICATION`, `ENVIRONMENT`, `DATA` and `PROCEDURE` divisions.
3. Commit with confidence.
4. Do not read the diff. It is very long.

## Philosophy

We believe that developers should never be limited by their choice of programming language, their understanding of the underlying technology, or the long-term maintainability of their applications.

**The future of web development started in 1959.**

## Contributing

Thank you for considering contributing to Laravel for COBOL! Pull requests are welcome, especially those written by humans who can still read COBOL. Please:

- Keep code within columns 8–72.
- Write keywords in UPPERCASE. All of them.
- Open an issue first for larger changes, so we can schedule a batch window to discuss it.

## Code of Conduct

Be kind and respectful to everyone — including the COBOL developers who were doing this before any of us were born.

## Security Vulnerabilities

If you discover a security vulnerability in Laravel for COBOL, please report it privately through [GitHub Security Advisories](../../security/advisories/new) rather than opening a public issue. All security vulnerabilities will be promptly addressed, within the next available batch window.

## License

Laravel for COBOL is open-sourced software licensed under the [MIT license](LICENSE).

---

<div align="center">

**Laravel for COBOL.** Ship confidently. Understand optionally.

<sub>Laravel for COBOL is an unofficial satirical project and is not affiliated with Laravel or Laravel Holdings Inc.</sub>

</div>
