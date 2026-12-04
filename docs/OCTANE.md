# Octane

Octane is the HTTP server that runs a Laravel for COBOL application. It is written in COBOL, speaks HTTP/1.0 and HTTP/1.1, and keeps the application loaded between requests, as Laravel Octane does for PHP. `./build/index` starts it. Settings, deployment and request limits are in the [README](../README.md#deployment); this document describes how the server works and why it is built this way.

| Program | Role |
| --- | --- |
| `framework/src/Server/HTTP-SERVER.cbl` | The master: configuration, the listening socket, forking and supervising workers, reload and shutdown |
| `framework/src/Server/HTTP-WORKER.cbl` | A worker: the `epoll` loop, connections, timeouts, writing responses |
| `framework/src/Server/HTTP-PARSER.cbl` | Parses one request from a connection's buffer into the `REQUEST` copybook |
| `framework/src/Http/RESPONSE-SEND.cbl` | Serialises `RESPONSE` into a status line, headers and body |

The copybooks `LIBC`, `OCTANE-CONFIG` and `HTTP-EXCHANGE` hold the libc constants, the settings the master hands to each worker, and the per-request framing state shared by the parser, the worker and `RESPONSE-SEND`.

## Processes

The master reads its settings, binds one listening socket and forks one worker per CPU. The CPU count is the number of online CPUs, capped by the cgroup quota in `/sys/fs/cgroup/cpu.max`, so `docker run --cpus 1` gives one worker. Each worker boots the framework once (`BOOTSTRAP` registers the routes and middleware) and then serves requests until it is told to stop.

There are no threads. libcob is not thread-safe, and every program's `WORKING-STORAGE` is a single static block per process, so two requests in one process at the same time would share every variable. Separate processes share nothing, and throughput grows with the number of CPUs.

The master never calls the application's programs. Workers load them after the fork, on their first `CALL`, so a worker started after `./cobtisan build` runs the new build. That is what makes reloading possible without a restart. The master itself runs only `INDEX`, `HTTP-SERVER` and `LOAD-ENVIRONMENT`, so a change to any of them needs a full restart; `cobtisan build` says so when it happens.

All workers wait on the same listening socket, registered with `EPOLLEXCLUSIVE` so that the kernel wakes one worker per new connection rather than all of them. A `SO_REUSEPORT` socket per worker would also spread the load, but it gives each worker its own backlog, and the connections queued on a worker's socket are lost when that worker is reloaded or recycled. With one shared socket the backlog belongs to the master, and a worker that stops accepting leaves its share to the others.

## The worker loop

Each worker runs a level-triggered `epoll` loop with three kinds of entry: the listening socket, a `signalfd`, and one entry per connection. An entry's data field holds 0 for the listener, -1 for the signals, and otherwise the connection's slot in a table of up to `OCTANE_MAX_CONNECTIONS` slots. Free slots are kept on a stack. Slots closed during a batch of events are released only after the batch, so a late event in the same batch cannot reach a new connection that took the slot over.

A connection is in one of three states:

- **Reading.** Input is appended to the connection's 16 KB buffer, allocated when the slot is first used and kept for the slot's next connection. After each read the parser is called on the buffer. A complete request is handed to `HTTP-KERNEL`, its response is written, and the request's bytes are dropped from the front of the buffer. The loop repeats while the buffer holds another complete request, so pipelined requests are answered in order.
- **Writing.** If `send` takes only part of a response, the rest is copied to a heap buffer and the connection waits for `EPOLLOUT`. It reads nothing until the response is out, which also keeps pipelined responses in order.
- **Closing.** After an error response, or a request that asked to close while more input had arrived, the worker half-closes the socket and reads and discards input until the client hangs up or two seconds pass. Closing a socket with unread input makes the kernel send a reset, and a reset can destroy the response before the client reads it.

Requests run synchronously inside the loop, as handlers do in Node. A request is CPU work plus reads of local indexed files, so nothing would be gained by suspending it; the loop exists so that one worker can hold many idle keep-alive connections and slow clients at once.

Once a second the worker refreshes the `Date` header, which it formats once per second rather than per response, and checks every connection's deadline. A connection that is idle between requests is closed after `OCTANE_KEEPALIVE_TIMEOUT`. One that has sent part of a request receives 408 after `OCTANE_REQUEST_TIMEOUT`, and one that has not read its response within the same time is closed. The clock counts whole seconds, so a timeout of n seconds ends between n and n + 1 seconds after it starts.

When every slot is taken, a new connection receives 503 and is closed without being read. When the process runs out of file descriptors, the worker stops accepting for one second instead of spinning on a listener that stays readable. The master raises the descriptor limit to its hard maximum before forking.

## Signals and lifecycle

No signal handler ever runs. The master blocks `SIGHUP`, `SIGINT`, `SIGQUIT`, `SIGTERM`, `SIGCHLD` and `SIGPIPE` and collects them with `sigtimedwait`, waking at least once a second to restart workers whose delay has passed. Workers inherit the mask across `fork` and read the same signals from a `signalfd` in their `epoll` set. A handler would interrupt COBOL at an arbitrary statement, and nothing in a COBOL program is safe to touch from one.

| Event | What happens |
| --- | --- |
| `SIGTERM`, `SIGINT` or `SIGQUIT` to the master | The master closes its listening socket and signals the workers. Each worker stops accepting, closes its idle connections, answers the requests in flight with `Connection: close` and exits. After `OCTANE_SHUTDOWN_TIMEOUT` the master kills what is left. A second signal stops everything at once. |
| `SIGHUP` to the master | The master re-reads `.env`, then for each worker starts a replacement and sends the old one `SIGTERM`, so it drains as above while the new one takes new connections. |
| A worker exits | The master starts another. If the worker failed (a non-zero return code or a signal) within two seconds of starting, the replacement waits 1 second, doubling on each repeated failure up to 30, so a broken build does not become a fork loop. |
| `OCTANE_MAX_REQUESTS` reached | The worker answers its last request with `Connection: close`, drains and exits with return code 0, and the master replaces it at once, as PHP-FPM's `pm.max_requests` does. |
| The master dies | Workers have asked the kernel for `SIGTERM` when their parent exits (`PR_SET_PDEATHSIG`), so they drain and exit rather than run unsupervised. |

## Application state between requests

A worker serves thousands of requests with the same loaded programs, and a COBOL program's `WORKING-STORAGE` keeps its values from one `CALL` to the next. A field a controller set for one request still holds that value at the start of the next. This is the same contract Laravel Octane imposes on PHP applications: a controller sets every field it reads before reading it. The generated controllers do.

Resetting state for the application, with `CANCEL` after each request or by generating programs `IS INITIAL`, was rejected: re-initialising a controller's `WORKING-STORAGE` costs about as much as the request itself. For the same reason the request path avoids `INITIALIZE` on large records. `RESPONSE` is 64 KB and `VIEW-DATA` 320 KB, so the framework resets the counts and lengths that say how much of them is in use (`MOVE 0 TO VD-COUNT` empties a view) rather than the records themselves.

With `APP_ENV=production` each worker keeps every template it has read, as `php artisan view:cache` would; edited templates are picked up by `./cobtisan octane:reload`. In other environments templates are read on every render.

## HTTP

The parser accepts what a reverse proxy or a well-behaved client sends: HTTP/1.0 and 1.1, keep-alive in both, pipelining, `Content-Length` and chunked request bodies with trailers, `Expect: 100-continue`, `HEAD`, and absolute-form targets. HTTP/1.1 requests need exactly one `Host` header.

It refuses messages whose length two parsers could read differently: `Content-Length` together with `Transfer-Encoding`, two different `Content-Length` values, a `Transfer-Encoding` other than `chunked`, obsolete line folding, and whitespace between a header name and its colon. Those differences between a proxy and the server behind it are what request smuggling exploits, so a message Octane accepts has only one reading.

The `REQUEST` copybook has fixed sizes, and a request that does not fit is refused before the application sees it, rather than truncated. The limits are listed in the [README](../README.md#limits). Error responses close the connection, with a body in the style of a z/OS message:

| Status | Body |
| --- | --- |
| 400 | `IEC020I MALFORMED REQUEST.` |
| 408 | `IEC030I THE BATCH WINDOW CLOSED.` |
| 413 | `IEC031I REQ-BODY IS PIC X(4000).` |
| 414 | `IEC032I REQ-PATH IS PIC X(200).` |
| 417 | `IEC033I ONLY 100-CONTINUE IS EXPECTED.` |
| 431 | `IEC034I HEADERS DO NOT FIT THE COPYBOOK.` |
| 501 | `IEC035I NOT IMPLEMENTED.` |
| 503 | `IEF099I ALL INITIATORS BUSY. TRY AGAIN SHORTLY.` |
| 505 | `IEC036I HTTP/1.0 AND HTTP/1.1 ONLY.` |

TLS and HTTP/2 are left to a reverse proxy, as they would be for a Node or axum service.

## Calling libc from COBOL

There is no C in the repository. `socket`, `accept4`, `epoll_wait`, `signalfd`, `fork` and the rest are reached with an ordinary dynamic `CALL`, and their arguments are passed `BY VALUE` or `BY REFERENCE` as C expects. A few details make that work:

- **`errno`** comes from `CALL 'CBL_GC_HOSTED' USING ptr BY CONTENT 'errno'`, which returns its address once; a `PIC S9(9) COMP-5` linkage item is then based on it. In cobc 3.1, `CALL ... RETURNING` a pointer does not compile, and returning into `PIC S9(18)` truncates to an `int`.
- **`size_t` arguments** are `PIC S9(18) COMP-5` items passed `BY VALUE`, so the callee's 64-bit register is fully defined. A four-byte item leaves the upper half of the register undefined on arm64.
- **Byte order.** `BINARY` and `COMP-X` items are big-endian, so a port held in `PIC 9(4) BINARY` is already in network byte order, with no `htons`.
- **`struct epoll_event`** is packed to 12 bytes, with its data at offset 4, on x86-64, and is 16 bytes, with its data at offset 8, elsewhere. The worker reads the machine name from `uname` to choose. Slot numbers fill the whole 64-bit data field, so byte order does not matter when reading it back.
- **Event flags.** COBOL has no bitwise AND, so `DECODE-FLAGS` takes the flags apart by subtraction from the highest bit down.
- **Heap buffers** for connection input and unsent output come from `ALLOCATE n CHARACTERS RETURNING ptr` and `FREE`, and are addressed through `SET ADDRESS OF` a linkage item.
- **Logging.** `DISPLAY` writes a line in several pieces, which interleave when several processes share standard error, so each log line is built in a buffer and written with a single `write(2)`.

## Logs

The master and the workers log to standard error. Each request adds an `IEF403I` line to `storage/logs/SYSOUT.log`.

| Message | Meaning |
| --- | --- |
| `$HASP373 OCTANE STARTED - INIT n - PID p` | Worker `n` started |
| `$HASP395 OCTANE ENDED - INIT n - RC=r` | Worker `n` exited with return code `r` |
| `IEF404I OCTANE INIT n - ENDED AFTER k REQUEST(S)` | Worker `n`'s own summary as it exits |
| `IEF450I OCTANE INIT n - ABEND=Sxxx (SIGNAL s)` | Worker `n` was killed by a signal: S0C4 for a segmentation fault, S222 for `SIGKILL` |
| `IEF450I OCTANE - ...` | A system call failed: the port is in use, or `bind`, `fork` or `epoll` failed |
| `IEF642I ...` | A setting is not a number, is out of range, or is not an IPv4 address |
| `$HASP000 OCTANE RELOADING INITIATORS` | `SIGHUP` received |
| `$HASP607 OCTANE DRAINING` | Shutdown has begun |
| `$HASP099 ALL AVAILABLE FUNCTIONS COMPLETE` | Every worker has exited and the master is about to |

## Alternatives considered

- **FastCGI or SCGI behind lighttpd.** FastCGI is a binary record protocol, so it means parsing those records in COBOL or linking libfcgi, and either protocol keeps a second server and a second hop. Behind a reverse proxy, the HTTP subset Octane implements is about as much COBOL as either protocol.
- **io_uring.** Its rings need memory barriers COBOL cannot express, liburing's helpers are inline functions with no symbol to `CALL`, and Docker's default seccomp profile blocks its system calls.
- **Blocking `accept` in each worker** (classic prefork) would serve one connection per process at a time, so keep-alive and slow clients would each hold a whole worker.
