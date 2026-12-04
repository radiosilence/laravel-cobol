      *> Cobtane, Laravel Octane for COBOL. The master process
      *> binds the port, starts the workers, restarts the ones that
      *> end, and drains them all on SIGTERM. In JES2 terms, this is
      *> JES and the workers are its initiators.
      *>
      *>   SIGTERM, SIGINT  drain and stop; a second one stops now
      *>   SIGHUP           start fresh workers, drain the old ones
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HTTP-SERVER.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL CPU-MAX-FILE
               ASSIGN TO '/sys/fs/cgroup/cpu.max'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.
           SELECT PID-FILE ASSIGN TO DYNAMIC WS-PID-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.

       DATA DIVISION.
       FILE SECTION.
       FD  CPU-MAX-FILE.
       01  CPU-MAX-LINE               PIC X(80).
       FD  PID-FILE.
       01  PID-LINE                   PIC X(20).

       WORKING-STORAGE SECTION.
       COPY LIBC.
       COPY COBTANE-CONFIG.
       78  MAX-WORKERS                VALUE 64.
       01  WS-PGM-WORKER              PIC X(30) VALUE 'HTTP-WORKER'.
       01  WS-PGM-LOAD-ENV            PIC X(30)
                                      VALUE 'LOAD-ENVIRONMENT'.
       01  WS-FS                      PIC XX.
       01  WS-RC                      PIC S9(9) COMP-5.
       01  WS-ONE                     PIC S9(9) COMP-5 VALUE 1.
       01  WS-NULL                    USAGE POINTER VALUE NULL.
       01  WS-ERRNO-PTR               USAGE POINTER.
       01  WS-MASTER-PID              PIC S9(9) COMP-5.
       01  WS-PID-PATH                PIC X(80).
       01  WS-PID-PATH-Z              PIC X(81).

       01  WS-ENV-NAME                PIC X(40).
       01  WS-ENV                     PIC X(80).
       01  WS-ENV-NUM                 PIC S9(9) COMP-5.
       01  WS-ENV-MIN                 PIC S9(9) COMP-5.
       01  WS-ENV-MAX                 PIC S9(9) COMP-5.
       01  WS-HOST                    PIC X(40) VALUE '0.0.0.0'.
       01  WS-HOST-Z                  PIC X(41).
       01  WS-PORT                    PIC S9(9) COMP-5 VALUE 8000.
       01  WS-PORT-ED                 PIC Z(4)9.
       01  WS-WORKERS-ED              PIC Z9.
       01  WS-NCPU                    PIC S9(9) COMP-5.
       01  WS-QUOTA-TXT               PIC X(20).
       01  WS-PERIOD-TXT              PIC X(20).
       01  WS-QUOTA                   PIC S9(18) COMP-5.
       01  WS-PERIOD                  PIC S9(18) COMP-5.

      *> struct sockaddr_in. BINARY fields are big-endian, which
      *> is network byte order, so the port needs no htons.
       01  WS-SOCKADDR.
           05  SA-FAMILY              PIC 9(4) COMP-5 VALUE 2.
           05  SA-PORT                PIC X(2) USAGE COMP-X.
           05  SA-ADDR                PIC X(4).
           05  FILLER                 PIC X(8) VALUE LOW-VALUES.
       01  WS-SOCKADDR-LEN            PIC S9(9) COMP-5 VALUE 16.

       01  WS-RLIMIT.
           05  RL-CUR                 PIC S9(18) COMP-5.
           05  RL-MAX                 PIC S9(18) COMP-5.
       01  WS-PDEATH-OPT              PIC S9(18) COMP-5
                                      VALUE 1.
       01  WS-PDEATH-SIG              PIC S9(18) COMP-5
                                      VALUE 15.

       01  WS-SIGINFO                 PIC X(128).
       01  WS-WAIT.
           05  WAIT-SEC               PIC S9(18) COMP-5 VALUE 1.
           05  WAIT-NSEC              PIC S9(18) COMP-5 VALUE 0.
       01  WS-TS.
           05  TS-SEC                 PIC S9(18) COMP-5.
           05  TS-NSEC                PIC S9(18) COMP-5.
       01  WS-NOW                     PIC S9(18) COMP-5.
       01  WS-SIGNO                   PIC S9(9) COMP-5.
       01  WS-STATUS                  PIC S9(9) COMP-5.
       01  WS-EXIT-CODE               PIC S9(9) COMP-5.
       01  WS-TERM-SIG                PIC S9(9) COMP-5.
       01  WS-PID                     PIC S9(9) COMP-5.
       01  WS-W                       PIC S9(9) COMP-5.
       01  WS-ALIVE                   PIC S9(9) COMP-5 VALUE 0.
       01  WS-SHUTDOWN                PIC X VALUE 'N'.
       01  WS-LISTEN-OPEN             PIC X VALUE 'N'.
       01  WS-DEADLINE                PIC S9(18) COMP-5.
       01  WS-ABEND                   PIC X(4).
       01  WS-NUM-ED                  PIC -(9)9.
       01  WS-ID-ED                   PIC Z9.
       01  WS-MSG-LINE.
           05  WS-MSG                 PIC X(200).
           05  FILLER                 PIC X.
       01  WS-LOG-LEN                 PIC S9(18) COMP-5.

       01  WS-WORKER-TABLE.
           05  WK OCCURS 64 TIMES.
               10  WK-PID             PIC S9(9) COMP-5.
               10  WK-OLD-PID         PIC S9(9) COMP-5.
               10  WK-STARTED         PIC S9(18) COMP-5.
               10  WK-RESPAWN-AT      PIC S9(18) COMP-5.
               10  WK-PENDING         PIC X.
               10  WK-BACKOFF         PIC S9(9) COMP-5.

       LINKAGE SECTION.
       01  LK-ERRNO                   PIC S9(9) COMP-5.

       PROCEDURE DIVISION.
       MAIN-LINE.
           CALL 'CBL_GC_HOSTED' USING WS-ERRNO-PTR
                                      BY CONTENT 'errno'
           SET ADDRESS OF LK-ERRNO TO WS-ERRNO-PTR
           CALL 'getpid' RETURNING WS-MASTER-PID
           CALL WS-PGM-LOAD-ENV
           PERFORM READ-CONFIG
           PERFORM RAISE-FILE-LIMIT
           PERFORM BLOCK-SIGNALS
           PERFORM OPEN-LISTENER
           PERFORM READ-CLOCK
           PERFORM WRITE-PID-FILE
           PERFORM ANNOUNCE
           INITIALIZE WS-WORKER-TABLE
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > OC-WORKERS
               PERFORM START-WORKER
           END-PERFORM
           PERFORM SUPERVISE
               UNTIL WS-SHUTDOWN = 'Y' AND WS-ALIVE = 0
           PERFORM CLOSE-LISTENER
           MOVE SPACES TO WS-PID-PATH-Z
           STRING WS-PID-PATH DELIMITED BY SPACE
                  X'00' DELIMITED BY SIZE INTO WS-PID-PATH-Z
           END-STRING
           CALL 'unlink' USING BY REFERENCE WS-PID-PATH-Z
               RETURNING WS-RC
           MOVE '$HASP099 ALL AVAILABLE FUNCTIONS COMPLETE' TO WS-MSG
           PERFORM SAY
           MOVE 0 TO RETURN-CODE
           GOBACK.

      *> -------------------------------------------- configuration
       READ-CONFIG.
           MOVE 'OCTANE_HOST' TO WS-ENV-NAME
           PERFORM READ-ENV
           IF WS-ENV NOT = SPACES
               MOVE WS-ENV TO WS-HOST
           END-IF

           MOVE 'OCTANE_PORT' TO WS-ENV-NAME
           MOVE 8000 TO WS-ENV-NUM
           MOVE 1 TO WS-ENV-MIN
           MOVE 65535 TO WS-ENV-MAX
           PERFORM READ-ENV-NUMBER
           MOVE WS-ENV-NUM TO WS-PORT

           PERFORM COUNT-CPUS
           MOVE 'COBTANE_WORKERS' TO WS-ENV-NAME
           MOVE WS-NCPU TO WS-ENV-NUM
           MOVE 1 TO WS-ENV-MIN
           MOVE MAX-WORKERS TO WS-ENV-MAX
           PERFORM READ-ENV-NUMBER
           MOVE WS-ENV-NUM TO OC-WORKERS

           MOVE 'COBTANE_MAX_CONNECTIONS' TO WS-ENV-NAME
           MOVE 1024 TO WS-ENV-NUM
           MOVE 1 TO WS-ENV-MIN
           MOVE 4096 TO WS-ENV-MAX
           PERFORM READ-ENV-NUMBER
           MOVE WS-ENV-NUM TO OC-MAX-CONNECTIONS

           MOVE 'COBTANE_MAX_REQUESTS' TO WS-ENV-NAME
           MOVE 0 TO WS-ENV-NUM
           MOVE 0 TO WS-ENV-MIN
           MOVE 999999999 TO WS-ENV-MAX
           PERFORM READ-ENV-NUMBER
           MOVE WS-ENV-NUM TO OC-MAX-REQUESTS

           MOVE 'COBTANE_KEEPALIVE_TIMEOUT' TO WS-ENV-NAME
           MOVE 5 TO WS-ENV-NUM
           MOVE 1 TO WS-ENV-MIN
           MOVE 3600 TO WS-ENV-MAX
           PERFORM READ-ENV-NUMBER
           MOVE WS-ENV-NUM TO OC-KEEPALIVE-TIMEOUT

           MOVE 'COBTANE_REQUEST_TIMEOUT' TO WS-ENV-NAME
           MOVE 10 TO WS-ENV-NUM
           MOVE 1 TO WS-ENV-MIN
           MOVE 3600 TO WS-ENV-MAX
           PERFORM READ-ENV-NUMBER
           MOVE WS-ENV-NUM TO OC-REQUEST-TIMEOUT

           MOVE 'COBTANE_SHUTDOWN_TIMEOUT' TO WS-ENV-NAME
           MOVE 8 TO WS-ENV-NUM
           MOVE 0 TO WS-ENV-MIN
           MOVE 3600 TO WS-ENV-MAX
           PERFORM READ-ENV-NUMBER
           MOVE WS-ENV-NUM TO OC-SHUTDOWN-TIMEOUT

           MOVE WS-PORT TO WS-PORT-ED
           MOVE SPACES TO WS-PID-PATH
           STRING 'storage/framework/cobtane-'
                  FUNCTION TRIM(WS-PORT-ED) '.pid'
                  DELIMITED BY SIZE INTO WS-PID-PATH
           END-STRING.

       READ-ENV.
           MOVE SPACES TO WS-ENV
           DISPLAY WS-ENV-NAME UPON ENVIRONMENT-NAME
           ACCEPT WS-ENV FROM ENVIRONMENT-VALUE.

      *> Reads WS-ENV-NAME into WS-ENV-NUM, which holds the default.
       READ-ENV-NUMBER.
           PERFORM READ-ENV
           IF WS-ENV = SPACES
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TEST-NUMVAL(WS-ENV) NOT = 0
               MOVE SPACES TO WS-MSG
               STRING 'IEF642I ' FUNCTION TRIM(WS-ENV-NAME)
                      ' IS NOT A NUMBER: ' FUNCTION TRIM(WS-ENV)
                      DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               PERFORM FAIL
           END-IF
           IF FUNCTION NUMVAL(WS-ENV) NOT =
                   FUNCTION INTEGER(FUNCTION NUMVAL(WS-ENV))
              OR FUNCTION NUMVAL(WS-ENV) < WS-ENV-MIN
              OR FUNCTION NUMVAL(WS-ENV) > WS-ENV-MAX
               MOVE SPACES TO WS-MSG
               MOVE WS-ENV-MAX TO WS-NUM-ED
               STRING 'IEF642I ' FUNCTION TRIM(WS-ENV-NAME)
                      ' IS OUT OF RANGE, MAXIMUM '
                      FUNCTION TRIM(WS-NUM-ED)
                      DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               PERFORM FAIL
           END-IF
           MOVE FUNCTION NUMVAL(WS-ENV) TO WS-ENV-NUM.

      *> One worker per CPU this container may use: the online CPUs,
      *> capped by the cgroup quota that docker --cpus sets.
       COUNT-CPUS.
           CALL 'sysconf' USING BY VALUE SC-NPROCESSORS-ONLN
               RETURNING WS-NCPU
           IF WS-NCPU < 1
               MOVE 1 TO WS-NCPU
           END-IF
           OPEN INPUT CPU-MAX-FILE
           IF WS-FS NOT = '00'
               EXIT PARAGRAPH
           END-IF
           READ CPU-MAX-FILE
               AT END MOVE SPACES TO CPU-MAX-LINE
           END-READ
           CLOSE CPU-MAX-FILE
           MOVE SPACES TO WS-QUOTA-TXT WS-PERIOD-TXT
           UNSTRING CPU-MAX-LINE DELIMITED BY ' '
               INTO WS-QUOTA-TXT WS-PERIOD-TXT
           END-UNSTRING
           IF FUNCTION TEST-NUMVAL(WS-QUOTA-TXT) NOT = 0
              OR FUNCTION TEST-NUMVAL(WS-PERIOD-TXT) NOT = 0
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION NUMVAL(WS-QUOTA-TXT) TO WS-QUOTA
           MOVE FUNCTION NUMVAL(WS-PERIOD-TXT) TO WS-PERIOD
           IF WS-PERIOD > 0
               COMPUTE WS-RC = (WS-QUOTA + WS-PERIOD - 1) / WS-PERIOD
               IF WS-RC >= 1 AND WS-RC < WS-NCPU
                   MOVE WS-RC TO WS-NCPU
               END-IF
           END-IF.

      *> ------------------------------------------------- process
       RAISE-FILE-LIMIT.
           CALL 'getrlimit' USING BY VALUE RLIMIT-NOFILE
                                  BY REFERENCE WS-RLIMIT
               RETURNING WS-RC
           IF WS-RC = 0 AND RL-CUR < RL-MAX
               MOVE RL-MAX TO RL-CUR
               CALL 'setrlimit' USING BY VALUE RLIMIT-NOFILE
                                      BY REFERENCE WS-RLIMIT
                   RETURNING WS-RC
           END-IF.

      *> Signals are blocked and collected with sigtimedwait here and
      *> a signalfd in the workers, so no handler ever interrupts
      *> COBOL. Workers inherit the mask across fork.
       BLOCK-SIGNALS.
           CALL 'sigemptyset' USING BY REFERENCE OC-SIGSET
               RETURNING WS-RC
           CALL 'sigaddset' USING BY REFERENCE OC-SIGSET
                                  BY VALUE SIGHUP RETURNING WS-RC
           CALL 'sigaddset' USING BY REFERENCE OC-SIGSET
                                  BY VALUE SIGINT RETURNING WS-RC
           CALL 'sigaddset' USING BY REFERENCE OC-SIGSET
                                  BY VALUE SIGQUIT RETURNING WS-RC
           CALL 'sigaddset' USING BY REFERENCE OC-SIGSET
                                  BY VALUE SIGTERM RETURNING WS-RC
           CALL 'sigaddset' USING BY REFERENCE OC-SIGSET
                                  BY VALUE SIGCHLD RETURNING WS-RC
           CALL 'sigaddset' USING BY REFERENCE OC-SIGSET
                                  BY VALUE SIGPIPE RETURNING WS-RC
           CALL 'sigprocmask' USING BY VALUE SIG-BLOCK
                                    BY REFERENCE OC-SIGSET
                                    BY VALUE WS-NULL
               RETURNING WS-RC.

       OPEN-LISTENER.
           CALL 'socket' USING BY VALUE AF-INET
               BY VALUE LISTEN-SOCKET-TYPE BY VALUE 0
               RETURNING OC-LISTEN-FD
           IF OC-LISTEN-FD < 0
               MOVE 'IEF450I COBTANE - SOCKET() FAILED' TO WS-MSG
               PERFORM FAIL
           END-IF
           CALL 'setsockopt' USING BY VALUE OC-LISTEN-FD
               BY VALUE SOL-SOCKET BY VALUE SO-REUSEADDR
               BY REFERENCE WS-ONE BY VALUE 4
               RETURNING WS-RC

           MOVE SPACES TO WS-HOST-Z
           STRING WS-HOST DELIMITED BY SPACE
                  X'00' DELIMITED BY SIZE
                  INTO WS-HOST-Z
           END-STRING
           CALL 'inet_pton' USING BY VALUE AF-INET
               BY REFERENCE WS-HOST-Z BY REFERENCE SA-ADDR
               RETURNING WS-RC
           IF WS-RC NOT = 1
               MOVE SPACES TO WS-MSG
               STRING 'IEF642I OCTANE_HOST IS NOT AN IPV4 ADDRESS: '
                      FUNCTION TRIM(WS-HOST)
                      DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               PERFORM FAIL
           END-IF
           MOVE WS-PORT TO SA-PORT

           CALL 'bind' USING BY VALUE OC-LISTEN-FD
               BY REFERENCE WS-SOCKADDR BY VALUE WS-SOCKADDR-LEN
               RETURNING WS-RC
           IF WS-RC NOT = 0
               MOVE SPACES TO WS-MSG
               IF LK-ERRNO = EADDRINUSE
                   STRING 'IEF450I COBTANE - PORT '
                          FUNCTION TRIM(WS-PORT-ED)
                          ' IS ALREADY IN USE'
                          DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               ELSE
                   MOVE LK-ERRNO TO WS-NUM-ED
                   STRING 'IEF450I COBTANE - BIND FAILED, ERRNO '
                          FUNCTION TRIM(WS-NUM-ED)
                          DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
               END-IF
               PERFORM FAIL
           END-IF
           CALL 'listen' USING BY VALUE OC-LISTEN-FD BY VALUE 4096
               RETURNING WS-RC
           IF WS-RC NOT = 0
               MOVE 'IEF450I COBTANE - LISTEN() FAILED' TO WS-MSG
               PERFORM FAIL
           END-IF
           MOVE 'Y' TO WS-LISTEN-OPEN.

       CLOSE-LISTENER.
           IF WS-LISTEN-OPEN = 'Y'
               CALL 'close' USING BY VALUE OC-LISTEN-FD
                   RETURNING WS-RC
               MOVE 'N' TO WS-LISTEN-OPEN
           END-IF.

       WRITE-PID-FILE.
           OPEN OUTPUT PID-FILE
           IF WS-FS = '00'
               MOVE WS-MASTER-PID TO WS-NUM-ED
               MOVE FUNCTION TRIM(WS-NUM-ED) TO PID-LINE
               WRITE PID-LINE
               CLOSE PID-FILE
           END-IF.

       ANNOUNCE.
           MOVE OC-WORKERS TO WS-WORKERS-ED
           MOVE SPACES TO WS-MSG
           PERFORM SAY
           STRING '   INFO  Cobtane server running on [http://'
                  FUNCTION TRIM(WS-HOST) ':'
                  FUNCTION TRIM(WS-PORT-ED) '] with '
                  FUNCTION TRIM(WS-WORKERS-ED) ' worker(s).'
                  DELIMITED BY SIZE INTO WS-MSG
           END-STRING
           PERFORM SAY
           MOVE '         Press Ctrl+C to drain the initiators.'
               TO WS-MSG
           PERFORM SAY
           MOVE SPACES TO WS-MSG
           PERFORM SAY.

      *> ------------------------------------------------- workers
       START-WORKER.
           CALL 'fork' RETURNING WS-PID
           EVALUATE TRUE
               WHEN WS-PID < 0
                   MOVE 'IEF450I COBTANE - FORK FAILED' TO WS-MSG
                   PERFORM SAY
                   COMPUTE WK-RESPAWN-AT(WS-W) = WS-NOW + 1
                   MOVE 'Y' TO WK-PENDING(WS-W)
               WHEN WS-PID = 0
                   PERFORM BECOME-WORKER
               WHEN OTHER
                   MOVE WS-PID TO WK-PID(WS-W)
                   MOVE WS-NOW TO WK-STARTED(WS-W)
                   MOVE 'N' TO WK-PENDING(WS-W)
                   ADD 1 TO WS-ALIVE
                   MOVE WS-W TO WS-ID-ED
                   MOVE WS-PID TO WS-NUM-ED
                   MOVE SPACES TO WS-MSG
                   STRING '$HASP373 COBTANE  STARTED - INIT '
                       FUNCTION TRIM(WS-ID-ED) ' - PID '
                       FUNCTION TRIM(WS-NUM-ED)
                       DELIMITED BY SIZE INTO WS-MSG
                   END-STRING
                   PERFORM SAY
           END-EVALUATE.

      *> In the child. It asks for SIGTERM if the master dies, then
      *> checks the master did not die before it asked.
       BECOME-WORKER.
           CALL 'prctl' USING BY VALUE WS-PDEATH-OPT
                              BY VALUE WS-PDEATH-SIG
               RETURNING WS-RC
           CALL 'getppid' RETURNING WS-PID
           IF WS-PID NOT = WS-MASTER-PID
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           MOVE WS-W TO OC-WORKER-ID
           CALL WS-PGM-WORKER USING COBTANE-CONFIG
           STOP RUN.

       SUPERVISE.
           CALL 'sigtimedwait' USING BY REFERENCE OC-SIGSET
                                     BY REFERENCE WS-SIGINFO
                                     BY REFERENCE WS-WAIT
               RETURNING WS-SIGNO
           PERFORM READ-CLOCK
           EVALUATE WS-SIGNO
               WHEN SIGTERM
               WHEN SIGINT
               WHEN SIGQUIT
                   PERFORM BEGIN-SHUTDOWN
               WHEN SIGHUP
                   PERFORM RELOAD-WORKERS
           END-EVALUATE
           PERFORM REAP-WORKERS
           IF WS-SHUTDOWN = 'Y'
               IF WS-NOW > WS-DEADLINE
                   MOVE SIGKILL TO WS-SIGNO
                   PERFORM SIGNAL-ALL
               END-IF
           ELSE
               PERFORM RESPAWN-DUE
           END-IF.

       REAP-WORKERS.
           PERFORM FOREVER
               CALL 'waitpid' USING BY VALUE -1
                                    BY REFERENCE WS-STATUS
                                    BY VALUE WNOHANG
                   RETURNING WS-PID
               IF WS-PID <= 0
                   EXIT PERFORM
               END-IF
               SUBTRACT 1 FROM WS-ALIVE
               PERFORM VARYING WS-W FROM 1 BY 1
                       UNTIL WS-W > OC-WORKERS
                   EVALUATE WS-PID
                       WHEN WK-OLD-PID(WS-W)
                           MOVE 0 TO WK-OLD-PID(WS-W)
                           PERFORM LOG-EXIT
                           EXIT PERFORM
                       WHEN WK-PID(WS-W)
                           MOVE 0 TO WK-PID(WS-W)
                           PERFORM LOG-EXIT
                           PERFORM SCHEDULE-RESPAWN
                           EXIT PERFORM
                   END-EVALUATE
               END-PERFORM
           END-PERFORM.

       LOG-EXIT.
           MOVE WS-W TO WS-ID-ED
           COMPUTE WS-TERM-SIG = FUNCTION MOD(WS-STATUS, 128)
           COMPUTE WS-EXIT-CODE =
               FUNCTION MOD(FUNCTION INTEGER(WS-STATUS / 256), 256)
           IF WS-TERM-SIG = 0
               MOVE WS-EXIT-CODE TO WS-NUM-ED
               MOVE SPACES TO WS-MSG
               STRING '$HASP395 COBTANE  ENDED - INIT '
                   FUNCTION TRIM(WS-ID-ED) ' - RC='
                   FUNCTION TRIM(WS-NUM-ED)
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               PERFORM SAY
           ELSE
               EVALUATE WS-TERM-SIG
                   WHEN 9      MOVE 'S222' TO WS-ABEND
                   WHEN 11     MOVE 'S0C4' TO WS-ABEND
                   WHEN 7      MOVE 'S0C4' TO WS-ABEND
                   WHEN 8      MOVE 'S0C9' TO WS-ABEND
                   WHEN 6      MOVE 'S0C1' TO WS-ABEND
                   WHEN OTHER  MOVE 'S0CX' TO WS-ABEND
               END-EVALUATE
               MOVE WS-TERM-SIG TO WS-NUM-ED
               MOVE SPACES TO WS-MSG
               STRING 'IEF450I COBTANE  INIT '
                   FUNCTION TRIM(WS-ID-ED) ' - ABEND=' WS-ABEND
                   ' (SIGNAL ' FUNCTION TRIM(WS-NUM-ED) ')'
                   DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               PERFORM SAY
           END-IF.

      *> A worker that fails within two seconds of starting is held
      *> back, doubling up to 30 seconds, so a broken build does not
      *> turn into a fork loop. One recycled by COBTANE_MAX_REQUESTS
      *> ends with RC=0 and is replaced at once.
       SCHEDULE-RESPAWN.
           IF WS-SHUTDOWN = 'Y'
               EXIT PARAGRAPH
           END-IF
           IF WS-NOW - WK-STARTED(WS-W) < 2
              AND (WS-TERM-SIG NOT = 0 OR WS-EXIT-CODE NOT = 0)
               IF WK-BACKOFF(WS-W) = 0
                   MOVE 1 TO WK-BACKOFF(WS-W)
               ELSE
                   COMPUTE WK-BACKOFF(WS-W) =
                       FUNCTION MIN(WK-BACKOFF(WS-W) * 2, 30)
               END-IF
           ELSE
               MOVE 0 TO WK-BACKOFF(WS-W)
           END-IF
           COMPUTE WK-RESPAWN-AT(WS-W) = WS-NOW + WK-BACKOFF(WS-W)
           MOVE 'Y' TO WK-PENDING(WS-W).

       RESPAWN-DUE.
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > OC-WORKERS
               IF WK-PENDING(WS-W) = 'Y'
                  AND WK-RESPAWN-AT(WS-W) <= WS-NOW
                   PERFORM START-WORKER
               END-IF
           END-PERFORM.

      *> Re-reads .env, then replaces each worker: the old one drains
      *> while the new one, which loads the modules afresh, takes
      *> new connections. A worker still draining from an earlier
      *> reload is left to finish on its own.
       RELOAD-WORKERS.
           IF WS-SHUTDOWN = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE '$HASP000 COBTANE  RELOADING INITIATORS' TO WS-MSG
           PERFORM SAY
           CALL WS-PGM-LOAD-ENV
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > OC-WORKERS
               IF WK-PID(WS-W) > 0
                   MOVE WK-PID(WS-W) TO WK-OLD-PID(WS-W)
                   CALL 'kill' USING BY VALUE WK-OLD-PID(WS-W)
                                     BY VALUE SIGTERM
                       RETURNING WS-RC
                   MOVE 0 TO WK-PID(WS-W) WK-BACKOFF(WS-W)
                   PERFORM START-WORKER
               END-IF
           END-PERFORM.

       BEGIN-SHUTDOWN.
           MOVE SIGTERM TO WS-SIGNO
           IF WS-SHUTDOWN = 'Y'
               PERFORM SIGNAL-ALL
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO WS-SHUTDOWN
           MOVE '$HASP607 COBTANE  DRAINING' TO WS-MSG
           PERFORM SAY
           PERFORM CLOSE-LISTENER
           COMPUTE WS-DEADLINE = WS-NOW + OC-SHUTDOWN-TIMEOUT + 1
           PERFORM SIGNAL-ALL.

       SIGNAL-ALL.
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > OC-WORKERS
               IF WK-PID(WS-W) > 0
                   CALL 'kill' USING BY VALUE WK-PID(WS-W)
                                     BY VALUE WS-SIGNO
                       RETURNING WS-RC
               END-IF
               IF WK-OLD-PID(WS-W) > 0
                   CALL 'kill' USING BY VALUE WK-OLD-PID(WS-W)
                                     BY VALUE WS-SIGNO
                       RETURNING WS-RC
               END-IF
           END-PERFORM.

       READ-CLOCK.
           CALL 'clock_gettime' USING BY VALUE CLOCK-MONOTONIC
                                      BY REFERENCE WS-TS
               RETURNING WS-RC
           MOVE TS-SEC TO WS-NOW.

       FAIL.
           PERFORM SAY
           MOVE 12 TO RETURN-CODE
           STOP RUN.

      *> One write() per line: DISPLAY writes a line in pieces, and
      *> the pieces of several processes would interleave.
       SAY.
           MOVE 0 TO WS-LOG-LEN
           IF WS-MSG NOT = SPACES
               MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-MSG TRAILING))
                   TO WS-LOG-LEN
           END-IF
           ADD 1 TO WS-LOG-LEN
           MOVE X'0A' TO WS-MSG-LINE(WS-LOG-LEN:1)
           CALL 'write' USING BY VALUE 2 BY REFERENCE WS-MSG-LINE
                              BY VALUE WS-LOG-LEN
               RETURNING WS-RC.
