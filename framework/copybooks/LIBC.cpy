      *> ---------------------------------------------------------
      *> LIBC - the constants Cobtane passes to Linux. The values
      *> are the same on x86-64 and arm64.
      *> ---------------------------------------------------------
       78  AF-INET                    VALUE 2.
       78  SOCK-STREAM                VALUE 1.
       78  SOCK-NONBLOCK              VALUE 2048.
       78  SOCK-CLOEXEC               VALUE 524288.
      *>   SOCK_STREAM + SOCK_NONBLOCK + SOCK_CLOEXEC
       78  LISTEN-SOCKET-TYPE         VALUE 526337.
      *>   SOCK_NONBLOCK + SOCK_CLOEXEC, for accept4
       78  ACCEPT-FLAGS               VALUE 526336.
       78  SOL-SOCKET                 VALUE 1.
       78  SO-REUSEADDR               VALUE 2.
       78  IPPROTO-TCP                VALUE 6.
       78  TCP-NODELAY                VALUE 1.
       78  MSG-NOSIGNAL               VALUE 16384.
      *>   MSG_DONTWAIT + MSG_NOSIGNAL
       78  MSG-NOWAIT-NOSIGNAL        VALUE 16448.
       78  SHUT-WR                    VALUE 1.

       78  EPOLL-CLOEXEC              VALUE 524288.
       78  EPOLL-CTL-ADD              VALUE 1.
       78  EPOLL-CTL-DEL              VALUE 2.
       78  EPOLL-CTL-MOD              VALUE 3.
       78  EPOLLIN                    VALUE 1.
       78  EPOLLOUT                   VALUE 4.
       78  EPOLLRDHUP                 VALUE 8192.
       78  EPOLLEXCLUSIVE             VALUE 268435456.

      *>   SFD_NONBLOCK + SFD_CLOEXEC
       78  SIGNALFD-FLAGS             VALUE 526336.
       78  SIG-BLOCK                  VALUE 0.
       78  SIGHUP                     VALUE 1.
       78  SIGINT                     VALUE 2.
       78  SIGQUIT                    VALUE 3.
       78  SIGKILL                    VALUE 9.
       78  SIGPIPE                    VALUE 13.
       78  SIGTERM                    VALUE 15.
       78  SIGCHLD                    VALUE 17.
       78  PR-SET-PDEATHSIG           VALUE 1.
       78  WNOHANG                    VALUE 1.

       78  EINTR                      VALUE 4.
       78  EAGAIN                     VALUE 11.
       78  ENFILE                     VALUE 23.
       78  EMFILE                     VALUE 24.
       78  EADDRINUSE                 VALUE 98.

      *>   O_RDWR + O_CREAT + O_CLOEXEC, and mode 0640, for DB-LOCK
       78  LOCK-FILE-FLAGS            VALUE 524354.
       78  LOCK-FILE-MODE             VALUE 416.
       78  LOCK-SH                    VALUE 1.
       78  LOCK-EX                    VALUE 2.

       78  CLOCK-REALTIME             VALUE 0.
       78  CLOCK-MONOTONIC            VALUE 1.
       78  RLIMIT-NOFILE              VALUE 7.
       78  SC-NPROCESSORS-ONLN        VALUE 84.
