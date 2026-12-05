# Cobtane

- [Introduction](#introduction)
- [Server prerequisites](#server-prerequisites)
- [Serving your application](#serving-your-application)
- [Coming from Laravel Octane](#coming-from-laravel-octane)
- [Serving behind a proxy](#serving-behind-a-proxy)
- [Configuration](#configuration)
- [WORKING-STORAGE and Cobtane](#working-storage-and-cobtane)
- [Limits](#limits)
- [Logs](#logs)
- [Under the hood](#under-the-hood)
- [Compared with Laravel Octane](#compared-with-laravel-octane)

## Introduction

Cobtane supercharges your application's performance by serving it from a high-powered application server written in COBOL. Cobtane boots your application once, keeps it in memory, and then feeds it requests at speeds previously reserved for the overnight batch run.

Laravel Octane needs FrankenPHP, Swoole or RoadRunner. There is no Swoole for COBOL, so we wrote one: about 2,000 lines of COBOL in `framework/src/Server`, and not a single line of C. We named it the way Artisan became cobtisan.

| Program | What it does | On a mainframe |
| ------- | ------------ | -------------- |
| `HTTP-SERVER.cbl` | The master. Binds the port, forks the workers, restarts the ones that fall over, reloads and stops them | JES2 |
| `HTTP-WORKER.cbl` | A worker. Runs an `epoll` loop over its connections and hands each request to your application | An initiator |
| `HTTP-PARSER.cbl` | Reads one request into the `REQUEST` copybook, or refuses it | Data entry, strict |
| `RESPONSE-SEND.cbl` | Turns `RESPONSE` into a status line, headers and a body | The line printer |

## Server prerequisites

Cobtane requires Linux 4.5 or later, for `epoll` with `EPOLLEXCLUSIVE`. Docker brings one along on macOS and Windows. z/OS support is with sales.

## Serving your application

```bash
./cobtisan serve
```

By default Cobtane listens on port 8000. In Docker, pick another port with `APP_PORT` in `.env` and leave `OCTANE_PORT` alone: the container keeps listening on 8000. Inside the container, the server itself is `./build/index`, which is what `serve` and the production image both run in the end.

### Specifying the worker count

Cobtane starts one worker per CPU it may use, so `docker run --cpus 2` gets two workers and a 64-core box gets 64. To choose for yourself:

```dotenv
COBTANE_WORKERS=4
```

### Specifying the max request count

To help prevent stray memory leaks, Cobtane can gracefully restart a worker once it has handled a given number of requests:

```dotenv
COBTANE_MAX_REQUESTS=500
```

The default, `0`, never restarts it. A COBOL program's memory is mostly fixed when it compiles, so there is less to leak than you might expect, but the option is there for those who have met your code.

### Reloading the workers

```bash
./cobtisan cobtane:reload
```

Cobtane starts a fresh worker for each old one, and the old ones finish their requests before they leave. Nothing is dropped and nothing restarts. Your application's `.env` is read again on the way.

`./cobtisan build` reloads for you after every build, so there is no `--watch`. You submit the build yourself, as is traditional. Three programs run in the master, which never reloads: `INDEX`, `HTTP-SERVER` and `LOAD-ENVIRONMENT`. When you change one of them, `build` tells you to restart.

### Stopping the server

```bash
./cobtisan cobtane:stop
```

`Ctrl+C` and `docker stop` do the same. Cobtane stops accepting connections, closes the idle ones, answers the requests already in flight with `Connection: close`, and exits. Anything still running after `COBTANE_SHUTDOWN_TIMEOUT` (8 seconds, comfortably inside Docker's 10) is cancelled. A second `Ctrl+C` stops everything at once, for the impatient.

## Coming from Laravel Octane

Cobtane is a drop-in replacement, give or take a programming language. `./cobtisan octane:start`, `octane:reload`, `octane:status` and `octane:stop` answer as well as their `cobtane:` names, so your runbooks survive the migration. `cobtane:start` takes `octane:start`'s `--host`, `--port`, `--workers` and `--max-requests`, and they win over `.env`:

```bash
./cobtisan cobtane:start --workers=4 --max-requests=500
```

`OCTANE_HOST` and `OCTANE_PORT` keep their Laravel names. Settings Laravel Octane doesn't have start with `COBTANE_`. Options that only make sense for PHP, such as `--server=swoole`, are accepted and ignored, which is how mainframes have handled new ideas since 1964.

## Serving behind a proxy

Cobtane speaks HTTP/1.0 and HTTP/1.1, in plain text, as was customary. For TLS and HTTP/2, put nginx, Caddy, Traefik or a load balancer in front of it, and point its health check at `GET /up`:

```
$ curl localhost:8000/up
IEE114I APPLICATION UP
```

Cobtane is strict about where one request ends and the next begins. It refuses `Content-Length` together with `Transfer-Encoding`, two different `Content-Length` values, any `Transfer-Encoding` but `chunked`, folded header lines, whitespace before a header's colon, and a bare CR or LF anywhere a line could end, chunk extensions and trailers included. A proxy and a server that disagree about those are how request smuggling works, so a request Cobtane accepts can only be read one way. COBOL has never trusted free-form input, and it is not about to start.

## Configuration

Cobtane reads its settings from the environment, then from `.env`, when it starts. They are read once: `cobtane:reload` refreshes your application's `.env`, but a change to an `OCTANE_` or `COBTANE_` setting needs a restart.

| Variable                    | Default     | Meaning |
| --------------------------- | ----------- | ------- |
| `OCTANE_HOST`               | `0.0.0.0`   | IPv4 address to listen on |
| `OCTANE_PORT`               | `8000`      | Port to listen on |
| `COBTANE_WORKERS`           | one per CPU | Worker processes, at most 64. The count respects the container's CPU limit |
| `COBTANE_MAX_CONNECTIONS`   | `1024`      | Open connections per worker, at most 4096. The next one gets 503 |
| `COBTANE_MAX_REQUESTS`      | `0`         | Restart a worker after this many requests. `0` never does |
| `COBTANE_KEEPALIVE_TIMEOUT` | `5`         | Seconds an idle keep-alive connection stays open |
| `COBTANE_REQUEST_TIMEOUT`   | `10`        | Seconds to send a whole request (or 408), and to read a whole response |
| `COBTANE_SHUTDOWN_TIMEOUT`  | `8`         | Seconds to finish the requests in flight after a stop |

With `APP_ENV=production`, the production image's default, each worker reads a template once and keeps it, as `view:cache` would. Edited a template? `./cobtisan cobtane:reload`.

## WORKING-STORAGE and Cobtane

Since Cobtane boots your application once and keeps it in memory while serving requests, there are a few caveats you should consider while building your application.

A COBOL program's `WORKING-STORAGE` is allocated once and keeps its values from one `CALL` to the next. Under CGI, "once" meant one request. Under Cobtane it means thousands, so whatever the last request left in a field is still there when the next one arrives. Set everything you read:

```cobol
       SHOW-ACTION.
      *>   The last request's view is still in VIEW-DATA.
           MOVE 0 TO VD-COUNT OF VIEW-DATA
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'USER-NAME'
                                 USER-NAME
```

The generated controllers already do. `MOVE 0 TO VD-COUNT` empties a view; `INITIALIZE VIEW-DATA` would too, by clearing all 320 KB of it on every request. Cobtane could also `CANCEL` your programs after each request and start them fresh, but that costs about as much as the request itself, so it doesn't.

> [!TIP]
> Laravel Octane asks the same of PHP developers, who didn't enjoy it either.

## Limits

Requests are parsed into the `REQUEST` copybook, so they have to fit it. Anything larger is refused before your application sees it, rather than quietly truncated.

| Part                               | Limit                      | Otherwise |
| ---------------------------------- | -------------------------- | --------- |
| Request line and headers           | 8 KB                       | 431 |
| Headers                            | 32, values up to 512 bytes | 431 |
| Path / query string                | 200 / 1000 bytes           | 414 |
| Body (`Content-Length` or chunked) | 4000 bytes                 | 413 |
| Response body                      | 64,000 bytes               | Truncated. It's `RES-BODY` |

Fixed-length records have run the world's banks for sixty years. Your headers will cope.

Every refusal comes with a message, in the house style:

| Status | Body |
| ------ | ---- |
| 400 | `IEC020I MALFORMED REQUEST.` |
| 408 | `IEC030I THE BATCH WINDOW CLOSED.` |
| 413 | `IEC031I REQ-BODY IS PIC X(4000).` |
| 414 | `IEC032I REQ-PATH IS PIC X(200).` |
| 417 | `IEC033I ONLY 100-CONTINUE IS EXPECTED.` |
| 431 | `IEC034I HEADERS DO NOT FIT THE COPYBOOK.` |
| 501 | `IEC035I NOT IMPLEMENTED.` |
| 503 | `IEF099I ALL INITIATORS BUSY. TRY AGAIN SHORTLY.` |
| 505 | `IEC036I HTTP/1.0 AND HTTP/1.1 ONLY.` |

## Logs

Cobtane logs to standard error in JES2's own words. Each request also adds an `IEF403I` line to `storage/logs/SYSOUT.log`.

| Message | Meaning |
| ------- | ------- |
| `$HASP373 COBTANE  STARTED - INIT n - PID p` | Worker `n` started |
| `$HASP395 COBTANE  ENDED - INIT n - RC=r` | Worker `n` exited with return code `r` |
| `IEF404I COBTANE  INIT n - ENDED AFTER k REQUEST(S)` | Worker `n` says goodbye |
| `IEF450I COBTANE  INIT n - ABEND=S0C4 (SIGNAL 11)` | Worker `n` crashed. `S0C4` is a segmentation fault, `S222` a `SIGKILL` |
| `IEF450I COBTANE - ...` | A system call failed: the port is in use, or `bind`, `fork` or `epoll` gave up |
| `IEF642I ...` | A setting is not a number, is out of range, or is not an IPv4 address |
| `$HASP000 COBTANE  RELOADING INITIATORS` | `cobtane:reload` |
| `$HASP607 COBTANE  DRAINING` | `cobtane:stop` |
| `$HASP099 ALL AVAILABLE FUNCTIONS COMPLETE` | Everyone has gone home |

## Under the hood

You don't need any of this to use Cobtane. Understanding remains optional.

### Processes

The master forks the workers and supervises them; each worker boots the framework once and serves requests until it is told to stop. There are no threads. libcob is not thread-safe, and every program's `WORKING-STORAGE` is one static block per process, so two requests in one process at once would share every variable. Processes share nothing, and throughput grows with the number of CPUs.

The master never `CALL`s your application. Workers load your programs after the fork, on their first `CALL`, which is why a fresh worker runs a fresh build and why reloading needs no restart.

All workers wait on one listening socket, registered with `EPOLLEXCLUSIVE` so the kernel wakes one worker per new connection instead of all of them. A `SO_REUSEPORT` socket per worker would spread the load too, but each worker would then own a backlog, and a worker that is reloaded takes its queued connections with it. With one socket, the backlog belongs to the master.

### The worker loop

Each worker runs a level-triggered `epoll` loop over the listening socket, a `signalfd` and its connections, the way Node does, but in the `PROCEDURE DIVISION`. A connection's entry carries its slot number in a table of up to `COBTANE_MAX_CONNECTIONS`. Slots closed during a batch of events are only freed after the batch, so a late event cannot land on the next connection to take the slot.

A connection is always doing one of three things:

- **Reading.** Input goes into the connection's 16 KB buffer, and the parser runs after every read. Each complete request goes to `HTTP-KERNEL`, its response is written, and its bytes leave the front of the buffer. If another complete request is waiting behind it, that one goes next, so pipelined requests are answered in order.
- **Writing.** If the socket takes only part of a response, the rest waits in a heap buffer for `EPOLLOUT`. The connection reads nothing more until it is out.
- **Closing.** After an error, the worker half-closes the socket and reads whatever the client is still sending, for up to two seconds, before closing. Closing with unread input makes the kernel send a reset, and a reset can destroy the error message before the client reads it.

Requests run synchronously inside the loop. Your controller is CPU work plus a read of an indexed file, so nothing would be gained by suspending it; the loop is there so that one worker can hold many idle keep-alive connections and slow clients at once.

Once a second, the worker rewrites the `Date` header and checks deadlines: idle keep-alive connections are closed, half-sent requests get 408, and clients that stopped reading their response are dropped. The clock counts whole seconds, so a 5-second timeout ends 5 to 6 seconds in. When every slot is taken, the next connection gets 503 without being read. When the process runs out of file descriptors, the worker stops accepting for a second rather than spin.

### Signals

No signal handler ever runs. The master blocks `SIGHUP`, `SIGINT`, `SIGQUIT`, `SIGTERM`, `SIGCHLD` and `SIGPIPE` and collects them with `sigtimedwait`; workers inherit the mask and read the same signals from a `signalfd` in their `epoll` loop. A handler would interrupt COBOL at an arbitrary statement, and nothing in a COBOL program is safe to touch from one.

| Event | What happens |
| ----- | ------------ |
| `SIGTERM`, `SIGINT` or `SIGQUIT` | The master closes the listening socket and tells the workers to drain, as in [Stopping the server](#stopping-the-server) |
| `SIGHUP` | The master re-reads `.env` and replaces the workers, as in [Reloading the workers](#reloading-the-workers) |
| A worker exits | The master starts another. One that fails within two seconds of starting waits a second before the next attempt, doubling each time up to 30, so a broken build does not become a fork bomb |
| `COBTANE_MAX_REQUESTS` reached | The worker drains and exits with `RC=0`, and is replaced at once |
| The master dies | The workers asked the kernel for a `SIGTERM` if that happened (`PR_SET_PDEATHSIG`), so they drain and leave rather than run unsupervised |

### Calling libc from COBOL

There is no C in the repository. `socket`, `accept4`, `epoll_wait`, `signalfd`, `fork` and the rest are reached with an ordinary dynamic `CALL`, and a certain amount of nerve.

- **`errno`** comes from `CALL 'CBL_GC_HOSTED' USING ptr BY CONTENT 'errno'`, which returns its address once, and a `PIC S9(9) COMP-5` linkage item is based on it. In cobc 3.1, `CALL ... RETURNING` a pointer does not compile, and returning into `PIC S9(18)` truncates to an `int`.
- **`size_t` arguments** are `PIC S9(18) COMP-5`, passed `BY VALUE`, so the callee's 64-bit register is fully defined. A four-byte item leaves the upper half to chance on arm64.
- **Byte order.** `BINARY` items are big-endian, so a port in `PIC 9(4) BINARY` is already in network byte order. `htons` was never needed. COBOL was there first.
- **`struct epoll_event`** is packed to 12 bytes on x86-64, with its data at offset 4, and is 16 bytes everywhere else, with its data at offset 8. The worker asks `uname` which machine it is on.
- **Event flags.** COBOL has no bitwise AND, so `DECODE-FLAGS` takes the flags apart by subtraction, from the highest bit down.
- **Heap buffers** come from `ALLOCATE n CHARACTERS RETURNING ptr` and `FREE`, and are read through `SET ADDRESS OF`.
- **Logging.** `DISPLAY` writes a line in several pieces, and the pieces of several processes interleave, so every log line goes out in one `write(2)`.

## Compared with Laravel Octane

| Laravel Octane | Here |
| -------------- | ---- |
| FrankenPHP, Swoole or RoadRunner | COBOL |
| `php artisan octane:start` | `./cobtisan cobtane:start`, or `serve` for Docker |
| `--watch` | `./cobtisan build`, submitted by hand |
| `--max-requests=500` | `--max-requests=500`, or `COBTANE_MAX_REQUESTS=500` |
| `Octane::concurrently()` | No threads. Submit two jobs |
| Ticks and intervals | Queues as JCL batch jobs: 🗓️ Planned |
| The Octane cache and tables | Indexed files. They were here first |
| HTTPS | Your proxy |

Some roads not taken:

- **FastCGI or SCGI behind lighttpd.** FastCGI is a binary record protocol, so it means parsing records in COBOL or linking libfcgi, and either way lighttpd stays as a second server and a second hop. Behind a proxy, the slice of HTTP that Cobtane implements is about as much COBOL as either protocol.
- **io_uring.** Its rings need memory barriers COBOL cannot express, liburing's helpers are inline functions with nothing to `CALL`, and Docker's default seccomp profile blocks it anyway, which settled the matter.
- **Blocking `accept` in each worker**, the classic prefork server. One connection per process at a time means every keep-alive client and every slow phone holds a whole worker.
