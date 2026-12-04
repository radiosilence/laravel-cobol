      *> A Cobtane worker: one epoll loop over every connection it
      *> holds. Each request runs to completion inside the loop, as
      *> a handler does in Node; the loop is there for keep-alive,
      *> slow clients and timeouts.
      *>
      *> A connection is READING until a whole request has arrived,
      *> WRITING while a response is too big for the socket buffer,
      *> and CLOSING while unread input drains after an error, so
      *> the client gets the error rather than a reset.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HTTP-WORKER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY LIBC.
       COPY REQUEST.
       COPY RESPONSE.
       COPY HTTP-EXCHANGE.
       78  IN-SIZE                    VALUE 16384.
       78  MAX-EVENTS                 VALUE 64.
       78  LINGER-SECONDS             VALUE 2.
       01  WS-PGM-PARSER              PIC X(30) VALUE 'HTTP-PARSER'.
       01  WS-PGM-KERNEL              PIC X(30) VALUE 'HTTP-KERNEL'.
       01  WS-PGM-SEND                PIC X(30) VALUE 'RESPONSE-SEND'.
       01  WS-PGM-BOOT                PIC X(30) VALUE 'BOOTSTRAP'.

       01  WS-ERRNO-PTR               USAGE POINTER.
       01  WS-NULL                    USAGE POINTER VALUE NULL.
       01  WS-P                       USAGE POINTER.
       01  WS-P2                      USAGE POINTER.
       01  WS-ONE                     PIC S9(9) COMP-5 VALUE 1.
       01  WS-RC                      PIC S9(9) COMP-5.
       01  WS-EPFD                    PIC S9(9) COMP-5.
       01  WS-SIGFD                   PIC S9(9) COMP-5.
       01  WS-FD                      PIC S9(9) COMP-5.
       01  WS-N                       PIC S9(9) COMP-5.
       01  WS-E                       PIC S9(9) COMP-5.
       01  WS-C                       PIC S9(9) COMP-5.
       01  WS-SAVED-C                 PIC S9(9) COMP-5.
       01  WS-GOT                     PIC S9(9) COMP-5.
       01  WS-SPACE                   PIC S9(9) COMP-5.
       01  WS-REST                    PIC S9(9) COMP-5.
       01  WS-LEN                     PIC S9(18) COMP-5.
       01  WS-SIGINFO-LEN             PIC S9(18) COMP-5 VALUE 128.
       01  WS-SCRATCH-LEN             PIC S9(18) COMP-5 VALUE 4096.
       01  WS-WAIT-MS                 PIC S9(9) COMP-5 VALUE 1000.
       01  WS-STATUS                  PIC 9(3).
       01  WS-MORE                    PIC X.

      *> struct epoll_event is packed to 12 bytes on x86-64 and is
      *> 16 bytes, with data at offset 8, everywhere else.
       01  WS-UTS                     PIC X(390).
       01  WS-EV-STRIDE               PIC S9(9) COMP-5 VALUE 16.
       01  WS-EV-DATA-AT              PIC S9(9) COMP-5 VALUE 9.
       01  WS-EVENTS                  PIC X(1024).
       01  WS-EV-OFF                  PIC S9(9) COMP-5.
       01  WS-EV                      PIC X(16).
       01  WS-U32                     PIC 9(9) COMP-5.
       01  WS-U32-X REDEFINES WS-U32  PIC X(4).
       01  WS-U64                     PIC S9(18) COMP-5.
       01  WS-U64-X REDEFINES WS-U64  PIC X(8).
       01  WS-FLAGS                   PIC 9(9) COMP-5.
       01  WS-DATA                    PIC S9(18) COMP-5.
       01  WS-IS-IN                   PIC X.
       01  WS-IS-OUT                  PIC X.
       01  WS-IS-ERR                  PIC X.
       01  WS-CTL-OP                  PIC S9(9) COMP-5.
       01  WS-CTL-FD                  PIC S9(9) COMP-5.
       01  WS-CTL-EVENTS              PIC 9(9) COMP-5.
       01  WS-CTL-DATA                PIC S9(18) COMP-5.

       01  WS-TS.
           05  TS-SEC                 PIC S9(18) COMP-5.
           05  TS-NSEC                PIC S9(18) COMP-5.
       01  WS-NOW                     PIC S9(18) COMP-5.
       01  WS-LAST-SWEEP              PIC S9(18) COMP-5 VALUE -1.
       01  WS-LAST-WALL               PIC S9(18) COMP-5 VALUE -1.
       01  WS-DAYS                    PIC S9(9) COMP-5.
       01  WS-SECS                    PIC S9(9) COMP-5.
       01  WS-REM                     PIC S9(9) COMP-5.
       01  WS-EPOCH-DAY               PIC S9(9) COMP-5.
       01  WS-YMD                     PIC 9(8).
       01  WS-YMD-X REDEFINES WS-YMD.
           05  YMD-YEAR               PIC 9(4).
           05  YMD-MONTH              PIC 99.
           05  YMD-DAY                PIC 99.
       01  WS-HH                      PIC 99.
       01  WS-MI                      PIC 99.
       01  WS-SS                      PIC 99.
       01  WS-DOW                     PIC S9(9) COMP-5.
       01  WS-DAY-NAMES               PIC X(21)
                                      VALUE 'SunMonTueWedThuFriSat'.
       01  WS-MONTH-NAMES             PIC X(36)
           VALUE 'JanFebMarAprMayJunJulAugSepOctNovDec'.
       01  WS-DATE                    PIC X(29).

       01  WS-LISTENING               PIC X VALUE 'Y'.
       01  WS-ACCEPT-PAUSED-UNTIL     PIC S9(18) COMP-5 VALUE 0.
       01  WS-DRAINING                PIC X VALUE 'N'.
       01  WS-DRAIN-DEADLINE          PIC S9(18) COMP-5.
       01  WS-DONE                    PIC X VALUE 'N'.
       01  WS-EXIT-CODE               PIC S9(9) COMP-5 VALUE 0.
       01  WS-ACTIVE                  PIC S9(9) COMP-5 VALUE 0.
       01  WS-SERVED                  PIC S9(9) COMP-5 VALUE 0.
       01  WS-HIGH                    PIC S9(9) COMP-5 VALUE 0.
       01  WS-ID-ED                   PIC Z9.
       01  WS-NUM-ED                  PIC Z(8)9.

       01  WS-CONNS.
           05  CONN OCCURS 4096 TIMES.
               10  CONN-FD            PIC S9(9) COMP-5.
               10  CONN-STATE         PIC X.
                   88  CONN-FREE      VALUE 'F' SPACE.
                   88  CONN-READING   VALUE 'R'.
                   88  CONN-WRITING   VALUE 'W'.
                   88  CONN-CLOSING   VALUE 'L'.
               10  CONN-IN-PTR        USAGE POINTER.
               10  CONN-IN-LEN        PIC S9(9) COMP-5.
               10  CONN-OUT-PTR       USAGE POINTER.
               10  CONN-OUT-LEN       PIC S9(9) COMP-5.
               10  CONN-OUT-OFF       PIC S9(9) COMP-5.
               10  CONN-DEADLINE      PIC S9(18) COMP-5.
               10  CONN-KEEP          PIC X.
               10  CONN-CONTINUED     PIC X.
      *> Free slots, and slots closed during this batch of events.
      *> Those wait until the batch is done, so a later event for
      *> the closed socket cannot land on a new one in its slot.
       01  WS-FREE-TOP                PIC S9(9) COMP-5 VALUE 0.
       01  WS-FREE-STACK.
           05  FREE-SLOT              PIC S9(9) COMP-5
                                      OCCURS 4096 TIMES.
       01  WS-RELEASE-TOP             PIC S9(9) COMP-5 VALUE 0.
       01  WS-RELEASE-STACK.
           05  RELEASE-SLOT           PIC S9(9) COMP-5
                                      OCCURS 4096 TIMES.

       01  WS-OUT                     PIC X(70000).
       01  WS-OUT-LEN                 PIC S9(9) COMP-5.
       01  WS-SIGINFO                 PIC X(128).
       01  WS-SCRATCH                 PIC X(4096).
       01  WS-CONTINUE                PIC X(25)
                                      VALUE 'HTTP/1.1 100 Continue'.
       01  WS-CONTINUE-Z              PIC X(25).
       01  WS-MESSAGE                 PIC X(120).
       01  WS-MSG-LINE.
           05  WS-MSG                 PIC X(200).
           05  FILLER                 PIC X.
       01  WS-LOG-LEN                 PIC S9(18) COMP-5.

       LINKAGE SECTION.
       COPY COBTANE-CONFIG.
       01  LK-ERRNO                   PIC S9(9) COMP-5.
       01  LK-IN                      PIC X(16384).
       01  LK-OUT                     PIC X(70000).

       PROCEDURE DIVISION USING COBTANE-CONFIG.
       MAIN-LINE.
           PERFORM SET-UP
           PERFORM TURN UNTIL WS-DONE = 'Y'
           MOVE OC-WORKER-ID TO WS-ID-ED
           MOVE WS-SERVED TO WS-NUM-ED
           MOVE SPACES TO WS-MSG
           STRING 'IEF404I COBTANE  INIT ' FUNCTION TRIM(WS-ID-ED)
               ' - ENDED AFTER ' FUNCTION TRIM(WS-NUM-ED)
               ' REQUEST(S)' DELIMITED BY SIZE INTO WS-MSG
           END-STRING
           PERFORM SAY
           MOVE WS-EXIT-CODE TO RETURN-CODE
           GOBACK.

      *> ------------------------------------------------- set-up
       SET-UP.
           CALL 'CBL_GC_HOSTED' USING WS-ERRNO-PTR
                                      BY CONTENT 'errno'
           SET ADDRESS OF LK-ERRNO TO WS-ERRNO-PTR

           CALL 'uname' USING BY REFERENCE WS-UTS RETURNING WS-RC
           IF WS-UTS(261:6) = 'x86_64' AND WS-UTS(267:1) = X'00'
               MOVE 12 TO WS-EV-STRIDE
               MOVE 5 TO WS-EV-DATA-AT
           END-IF

           CALL WS-PGM-BOOT

           CALL 'epoll_create1' USING BY VALUE EPOLL-CLOEXEC
               RETURNING WS-EPFD
           CALL 'signalfd' USING BY VALUE -1
                                 BY REFERENCE OC-SIGSET
                                 BY VALUE SIGNALFD-FLAGS
               RETURNING WS-SIGFD
           IF WS-EPFD < 0 OR WS-SIGFD < 0
               MOVE 'IEF450I COBTANE - EPOLL SET-UP FAILED' TO WS-MSG
               PERFORM SAY
               MOVE 12 TO RETURN-CODE
               STOP RUN
           END-IF

      *>   EPOLLEXCLUSIVE wakes one worker per new connection
      *>   instead of all of them.
           MOVE EPOLL-CTL-ADD TO WS-CTL-OP
           MOVE OC-LISTEN-FD TO WS-CTL-FD
           COMPUTE WS-CTL-EVENTS = EPOLLIN + EPOLLEXCLUSIVE
           MOVE 0 TO WS-CTL-DATA
           PERFORM EPOLL-CTL
           MOVE WS-SIGFD TO WS-CTL-FD
           MOVE EPOLLIN TO WS-CTL-EVENTS
           MOVE -1 TO WS-CTL-DATA
           PERFORM EPOLL-CTL

           PERFORM VARYING WS-C FROM OC-MAX-CONNECTIONS BY -1
                   UNTIL WS-C < 1
               ADD 1 TO WS-FREE-TOP
               MOVE WS-C TO FREE-SLOT(WS-FREE-TOP)
           END-PERFORM

           MOVE SPACES TO WS-CONTINUE-Z
           STRING 'HTTP/1.1 100 Continue' X'0D0A0D0A'
               DELIMITED BY SIZE INTO WS-CONTINUE-Z
           END-STRING
           PERFORM READ-CLOCK
           PERFORM REFRESH-DATE.

      *> --------------------------------------------- event loop
       TURN.
           CALL 'epoll_wait' USING BY VALUE WS-EPFD
                                   BY REFERENCE WS-EVENTS
                                   BY VALUE MAX-EVENTS
                                   BY VALUE WS-WAIT-MS
               RETURNING WS-N
           PERFORM READ-CLOCK
           IF WS-N < 0 AND LK-ERRNO NOT = EINTR
               MOVE 'IEF450I COBTANE - EPOLL_WAIT FAILED' TO WS-MSG
               PERFORM SAY
               MOVE 12 TO WS-EXIT-CODE
               MOVE 'Y' TO WS-DONE
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-E FROM 1 BY 1 UNTIL WS-E > WS-N
               PERFORM DISPATCH-EVENT
           END-PERFORM
           IF WS-NOW NOT = WS-LAST-SWEEP
               PERFORM SWEEP
           END-IF
           PERFORM RELEASE-SLOTS
           IF WS-DRAINING = 'Y'
               IF WS-ACTIVE = 0 OR WS-NOW >= WS-DRAIN-DEADLINE
                   MOVE 'Y' TO WS-DONE
               END-IF
           END-IF.

       DISPATCH-EVENT.
           COMPUTE WS-EV-OFF = (WS-E - 1) * WS-EV-STRIDE + 1
           MOVE WS-EVENTS(WS-EV-OFF:4) TO WS-U32-X
           MOVE WS-U32 TO WS-FLAGS
           ADD WS-EV-DATA-AT TO WS-EV-OFF
           SUBTRACT 1 FROM WS-EV-OFF
           MOVE WS-EVENTS(WS-EV-OFF:8) TO WS-U64-X
           MOVE WS-U64 TO WS-DATA
           EVALUATE TRUE
               WHEN WS-DATA = 0
                   PERFORM ACCEPT-CONNECTIONS
               WHEN WS-DATA < 0
                   PERFORM READ-SIGNALS
               WHEN OTHER
                   MOVE WS-DATA TO WS-C
                   PERFORM DECODE-FLAGS
                   PERFORM SERVICE-CONNECTION
           END-EVALUATE.

      *> COBOL has no bitwise AND, so the flags come apart from the
      *> top: EPOLLRDHUP 8192, HUP 16, ERR 8, OUT 4, PRI 2, IN 1.
       DECODE-FLAGS.
           MOVE 'N' TO WS-IS-IN WS-IS-OUT WS-IS-ERR
           IF WS-FLAGS >= 16384
               MOVE FUNCTION MOD(WS-FLAGS, 16384) TO WS-FLAGS
           END-IF
           IF WS-FLAGS >= 8192
               SUBTRACT 8192 FROM WS-FLAGS
               MOVE 'Y' TO WS-IS-IN
           END-IF
           IF WS-FLAGS >= 16
               SUBTRACT 16 FROM WS-FLAGS
               MOVE 'Y' TO WS-IS-IN
           END-IF
           IF WS-FLAGS >= 8
               SUBTRACT 8 FROM WS-FLAGS
               MOVE 'Y' TO WS-IS-ERR
           END-IF
           IF WS-FLAGS >= 4
               SUBTRACT 4 FROM WS-FLAGS
               MOVE 'Y' TO WS-IS-OUT
           END-IF
           IF WS-FLAGS >= 2
               SUBTRACT 2 FROM WS-FLAGS
           END-IF
           IF WS-FLAGS >= 1
               MOVE 'Y' TO WS-IS-IN
           END-IF.

      *> A hang-up is reported as input: the read that follows sees
      *> the end of the stream, after any request that came first.
       SERVICE-CONNECTION.
           IF CONN-FREE(WS-C)
               EXIT PARAGRAPH
           END-IF
           IF WS-IS-ERR = 'Y'
               PERFORM CLOSE-CONNECTION
               EXIT PARAGRAPH
           END-IF
           EVALUATE TRUE
               WHEN CONN-READING(WS-C) AND WS-IS-IN = 'Y'
                   PERFORM READ-REQUEST
               WHEN CONN-WRITING(WS-C)
                   PERFORM WRITE-PENDING
               WHEN CONN-CLOSING(WS-C)
                   PERFORM DRAIN-LINGER
           END-EVALUATE.

      *> ------------------------------------------------- accept
       ACCEPT-CONNECTIONS.
           IF WS-LISTENING NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           PERFORM 32 TIMES
               CALL 'accept4' USING BY VALUE OC-LISTEN-FD
                                    BY VALUE WS-NULL
                                    BY VALUE WS-NULL
                                    BY VALUE ACCEPT-FLAGS
                   RETURNING WS-FD
               IF WS-FD < 0
                   IF LK-ERRNO = EMFILE OR LK-ERRNO = ENFILE
                       PERFORM PAUSE-ACCEPTING
                   END-IF
                   EXIT PERFORM
               END-IF
               PERFORM ADOPT-CONNECTION
           END-PERFORM.

       ADOPT-CONNECTION.
           IF WS-FREE-TOP = 0
               PERFORM REFUSE-CONNECTION
               EXIT PARAGRAPH
           END-IF
           MOVE FREE-SLOT(WS-FREE-TOP) TO WS-C
           IF CONN-IN-PTR(WS-C) = NULL
               ALLOCATE IN-SIZE CHARACTERS
                   RETURNING CONN-IN-PTR(WS-C)
               IF CONN-IN-PTR(WS-C) = NULL
                   PERFORM REFUSE-CONNECTION
                   EXIT PARAGRAPH
               END-IF
           END-IF
           SUBTRACT 1 FROM WS-FREE-TOP
           IF WS-C > WS-HIGH
               MOVE WS-C TO WS-HIGH
           END-IF
           MOVE WS-FD TO CONN-FD(WS-C)
           SET CONN-READING(WS-C) TO TRUE
           MOVE 0 TO CONN-IN-LEN(WS-C) CONN-OUT-LEN(WS-C)
                     CONN-OUT-OFF(WS-C)
           MOVE 'Y' TO CONN-KEEP(WS-C)
           MOVE 'N' TO CONN-CONTINUED(WS-C)
           COMPUTE CONN-DEADLINE(WS-C) = WS-NOW + OC-REQUEST-TIMEOUT
           CALL 'setsockopt' USING BY VALUE WS-FD
               BY VALUE IPPROTO-TCP BY VALUE TCP-NODELAY
               BY REFERENCE WS-ONE BY VALUE 4
               RETURNING WS-RC
           MOVE EPOLL-CTL-ADD TO WS-CTL-OP
           MOVE WS-FD TO WS-CTL-FD
           COMPUTE WS-CTL-EVENTS = EPOLLIN + EPOLLRDHUP
           MOVE WS-C TO WS-CTL-DATA
           PERFORM EPOLL-CTL
           ADD 1 TO WS-ACTIVE
      *>   A socket epoll will not watch would hold its slot forever.
           IF WS-RC NOT = 0
               PERFORM CLOSE-CONNECTION
           END-IF.

      *> No slot or no memory: answer 503 without reading anything.
       REFUSE-CONNECTION.
           MOVE 503 TO WS-STATUS
           MOVE 'IEF099I ALL INITIATORS BUSY. TRY AGAIN SHORTLY.'
               TO WS-MESSAGE
           PERFORM BUILD-ERROR
           MOVE WS-OUT-LEN TO WS-LEN
           CALL 'send' USING BY VALUE WS-FD BY REFERENCE WS-OUT
                             BY VALUE WS-LEN
                             BY VALUE MSG-NOWAIT-NOSIGNAL
               RETURNING WS-RC
           CALL 'close' USING BY VALUE WS-FD RETURNING WS-RC.

      *> Out of file descriptors: stop accepting for a second rather
      *> than spin on a listener that stays readable.
       PAUSE-ACCEPTING.
           MOVE EPOLL-CTL-DEL TO WS-CTL-OP
           MOVE OC-LISTEN-FD TO WS-CTL-FD
           PERFORM EPOLL-CTL
           MOVE 'N' TO WS-LISTENING
           COMPUTE WS-ACCEPT-PAUSED-UNTIL = WS-NOW + 1.

      *> ------------------------------------------------- reading
       READ-REQUEST.
           COMPUTE WS-SPACE = IN-SIZE - CONN-IN-LEN(WS-C)
           IF WS-SPACE <= 0
               MOVE 431 TO WS-STATUS
               PERFORM REJECT-REQUEST
               EXIT PARAGRAPH
           END-IF
           SET WS-P TO CONN-IN-PTR(WS-C)
           SET WS-P UP BY CONN-IN-LEN(WS-C)
           MOVE WS-SPACE TO WS-LEN
           CALL 'read' USING BY VALUE CONN-FD(WS-C)
                             BY VALUE WS-P
                             BY VALUE WS-LEN
               RETURNING WS-GOT
           EVALUATE TRUE
               WHEN WS-GOT > 0
                   IF CONN-IN-LEN(WS-C) = 0
                       COMPUTE CONN-DEADLINE(WS-C) =
                           WS-NOW + OC-REQUEST-TIMEOUT
                   END-IF
                   ADD WS-GOT TO CONN-IN-LEN(WS-C)
                   PERFORM PROCESS-BUFFER
               WHEN WS-GOT = 0
                   PERFORM CLOSE-CONNECTION
               WHEN LK-ERRNO = EAGAIN
                   CONTINUE
               WHEN OTHER
                   PERFORM CLOSE-CONNECTION
           END-EVALUATE.

      *> Handles every complete request in the buffer, so pipelined
      *> requests are answered in order.
       PROCESS-BUFFER.
           MOVE 'Y' TO WS-MORE
           PERFORM UNTIL WS-MORE = 'N'
               MOVE 'N' TO WS-MORE
               IF CONN-READING(WS-C) AND CONN-IN-LEN(WS-C) > 0
                   SET ADDRESS OF LK-IN TO CONN-IN-PTR(WS-C)
                   CALL WS-PGM-PARSER USING LK-IN CONN-IN-LEN(WS-C)
                                            HTTP-EXCHANGE REQUEST
                   EVALUATE TRUE
                       WHEN HX-COMPLETE
                           PERFORM HANDLE-REQUEST
                           MOVE 'Y' TO WS-MORE
                       WHEN HX-ERROR
                           MOVE HX-ERROR-STATUS TO WS-STATUS
                           PERFORM REJECT-REQUEST
                       WHEN HX-WANTS-CONTINUE
                           PERFORM SEND-CONTINUE
                   END-EVALUATE
               END-IF
           END-PERFORM.

       SEND-CONTINUE.
           IF CONN-CONTINUED(WS-C) = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE 'Y' TO CONN-CONTINUED(WS-C)
           MOVE 25 TO WS-LEN
           CALL 'send' USING BY VALUE CONN-FD(WS-C)
                             BY REFERENCE WS-CONTINUE-Z
                             BY VALUE WS-LEN BY VALUE MSG-NOSIGNAL
               RETURNING WS-RC
      *>   Half an interim response would run into the final one.
           IF WS-RC >= 0 AND WS-RC < 25
               PERFORM CLOSE-CONNECTION
           END-IF.

       HANDLE-REQUEST.
           MOVE 'N' TO CONN-CONTINUED(WS-C)
           IF WS-DRAINING = 'Y'
               MOVE 'N' TO HX-KEEP-ALIVE
           END-IF
           ADD 1 TO WS-SERVED
           IF OC-MAX-REQUESTS > 0 AND WS-SERVED >= OC-MAX-REQUESTS
               MOVE 'N' TO HX-KEEP-ALIVE
           END-IF
           MOVE HX-KEEP-ALIVE TO CONN-KEEP(WS-C)
           CALL WS-PGM-KERNEL USING REQUEST RESPONSE
           MOVE WS-DATE TO HX-DATE
           CALL WS-PGM-SEND USING RESPONSE HTTP-EXCHANGE
                                  WS-OUT WS-OUT-LEN
           PERFORM CONSUME-INPUT
           PERFORM SEND-OUT
           IF OC-MAX-REQUESTS > 0 AND WS-SERVED >= OC-MAX-REQUESTS
              AND WS-DRAINING = 'N'
               PERFORM BEGIN-DRAIN
           END-IF.

      *> Drops the request just handled from the front of the
      *> buffer, keeping whatever was pipelined behind it.
       CONSUME-INPUT.
           COMPUTE WS-REST = CONN-IN-LEN(WS-C) - HX-CONSUMED
           IF WS-REST > 0
               SET WS-P TO CONN-IN-PTR(WS-C)
               SET WS-P2 TO WS-P
               SET WS-P2 UP BY HX-CONSUMED
               MOVE WS-REST TO WS-LEN
               CALL 'memmove' USING BY VALUE WS-P BY VALUE WS-P2
                                    BY VALUE WS-LEN
           ELSE
               MOVE 0 TO WS-REST
           END-IF
           MOVE WS-REST TO CONN-IN-LEN(WS-C).

      *> ------------------------------------------------- writing
       SEND-OUT.
           MOVE WS-OUT-LEN TO WS-LEN
           CALL 'send' USING BY VALUE CONN-FD(WS-C)
                             BY REFERENCE WS-OUT
                             BY VALUE WS-LEN BY VALUE MSG-NOSIGNAL
               RETURNING WS-GOT
           IF WS-GOT < 0
               IF LK-ERRNO = EAGAIN
                   MOVE 0 TO WS-GOT
               ELSE
                   PERFORM CLOSE-CONNECTION
                   EXIT PARAGRAPH
               END-IF
           END-IF
           IF WS-GOT >= WS-OUT-LEN
               PERFORM AFTER-RESPONSE
               EXIT PARAGRAPH
           END-IF
      *>   The socket buffer is full: park the rest and wait until
      *>   the socket is writable.
           COMPUTE CONN-OUT-LEN(WS-C) = WS-OUT-LEN - WS-GOT
           MOVE 0 TO CONN-OUT-OFF(WS-C)
           ALLOCATE CONN-OUT-LEN(WS-C) CHARACTERS
               RETURNING CONN-OUT-PTR(WS-C)
           IF CONN-OUT-PTR(WS-C) = NULL
               PERFORM CLOSE-CONNECTION
               EXIT PARAGRAPH
           END-IF
           SET ADDRESS OF LK-OUT TO CONN-OUT-PTR(WS-C)
           MOVE WS-OUT(WS-GOT + 1:CONN-OUT-LEN(WS-C))
               TO LK-OUT(1:CONN-OUT-LEN(WS-C))
           SET CONN-WRITING(WS-C) TO TRUE
           COMPUTE CONN-DEADLINE(WS-C) = WS-NOW + OC-REQUEST-TIMEOUT
           MOVE EPOLL-CTL-MOD TO WS-CTL-OP
           MOVE CONN-FD(WS-C) TO WS-CTL-FD
           MOVE EPOLLOUT TO WS-CTL-EVENTS
           MOVE WS-C TO WS-CTL-DATA
           PERFORM EPOLL-CTL.

       WRITE-PENDING.
           SET WS-P TO CONN-OUT-PTR(WS-C)
           SET WS-P UP BY CONN-OUT-OFF(WS-C)
           COMPUTE WS-LEN = CONN-OUT-LEN(WS-C) - CONN-OUT-OFF(WS-C)
           CALL 'send' USING BY VALUE CONN-FD(WS-C)
                             BY VALUE WS-P
                             BY VALUE WS-LEN BY VALUE MSG-NOSIGNAL
               RETURNING WS-GOT
           IF WS-GOT < 0
               IF LK-ERRNO NOT = EAGAIN
                   PERFORM CLOSE-CONNECTION
               END-IF
               EXIT PARAGRAPH
           END-IF
           ADD WS-GOT TO CONN-OUT-OFF(WS-C)
           IF CONN-OUT-OFF(WS-C) < CONN-OUT-LEN(WS-C)
               EXIT PARAGRAPH
           END-IF
           FREE CONN-OUT-PTR(WS-C)
           SET CONN-OUT-PTR(WS-C) TO NULL
           MOVE 0 TO CONN-OUT-LEN(WS-C) CONN-OUT-OFF(WS-C)
           IF CONN-KEEP(WS-C) = 'Y'
               MOVE EPOLL-CTL-MOD TO WS-CTL-OP
               MOVE CONN-FD(WS-C) TO WS-CTL-FD
               COMPUTE WS-CTL-EVENTS = EPOLLIN + EPOLLRDHUP
               MOVE WS-C TO WS-CTL-DATA
               PERFORM EPOLL-CTL
           END-IF
           PERFORM AFTER-RESPONSE
           IF CONN-READING(WS-C)
               PERFORM PROCESS-BUFFER
           END-IF.

       AFTER-RESPONSE.
           IF CONN-KEEP(WS-C) = 'Y'
               SET CONN-READING(WS-C) TO TRUE
               IF CONN-IN-LEN(WS-C) = 0
                   COMPUTE CONN-DEADLINE(WS-C) =
                       WS-NOW + OC-KEEPALIVE-TIMEOUT
               ELSE
                   COMPUTE CONN-DEADLINE(WS-C) =
                       WS-NOW + OC-REQUEST-TIMEOUT
               END-IF
           ELSE
               IF CONN-IN-LEN(WS-C) > 0
                   PERFORM LINGER-CLOSE
               ELSE
                   PERFORM CLOSE-CONNECTION
               END-IF
           END-IF.

      *> ------------------------------------------- errors, closing
      *> Answers a request the parser refused, then closes.
       REJECT-REQUEST.
           EVALUATE WS-STATUS
               WHEN 400 MOVE 'IEC020I MALFORMED REQUEST.'
                            TO WS-MESSAGE
               WHEN 408 MOVE 'IEC030I THE BATCH WINDOW CLOSED.'
                            TO WS-MESSAGE
               WHEN 413 MOVE 'IEC031I REQ-BODY IS PIC X(4000).'
                            TO WS-MESSAGE
               WHEN 414 MOVE 'IEC032I REQ-PATH IS PIC X(200).'
                            TO WS-MESSAGE
               WHEN 417 MOVE 'IEC033I ONLY 100-CONTINUE IS EXPECTED.'
                            TO WS-MESSAGE
               WHEN 431 MOVE 'IEC034I HEADERS DO NOT FIT THE COPYBOOK.'
                            TO WS-MESSAGE
               WHEN 501 MOVE 'IEC035I NOT IMPLEMENTED.'
                            TO WS-MESSAGE
               WHEN 505 MOVE 'IEC036I HTTP/1.0 AND HTTP/1.1 ONLY.'
                            TO WS-MESSAGE
               WHEN OTHER MOVE 'IEC000I REQUEST REFUSED.'
                            TO WS-MESSAGE
           END-EVALUATE
           MOVE CONN-FD(WS-C) TO WS-FD
           PERFORM BUILD-ERROR
           MOVE 'N' TO CONN-KEEP(WS-C)
           MOVE WS-OUT-LEN TO WS-LEN
           CALL 'send' USING BY VALUE WS-FD BY REFERENCE WS-OUT
                             BY VALUE WS-LEN BY VALUE MSG-NOSIGNAL
               RETURNING WS-GOT
           IF WS-GOT = WS-OUT-LEN
               PERFORM LINGER-CLOSE
           ELSE
               PERFORM CLOSE-CONNECTION
           END-IF.

       BUILD-ERROR.
           MOVE WS-STATUS TO RES-STATUS
           MOVE 'text/plain; charset=utf-8' TO RES-CONTENT-TYPE
           MOVE 0 TO RES-HEADER-COUNT
           STRING FUNCTION TRIM(WS-MESSAGE) X'0A'
               DELIMITED BY SIZE INTO RES-BODY
           END-STRING
           COMPUTE RES-BODY-LEN =
               FUNCTION LENGTH(FUNCTION TRIM(WS-MESSAGE)) + 1
           MOVE 'N' TO HX-KEEP-ALIVE HX-HEAD
           MOVE 1 TO HX-MINOR-VERSION
           MOVE WS-DATE TO HX-DATE
           CALL WS-PGM-SEND USING RESPONSE HTTP-EXCHANGE
                                  WS-OUT WS-OUT-LEN.

      *> Half-closes and reads until the client hangs up or two
      *> seconds pass. Closing with unread input would send a reset,
      *> and a reset can destroy the response before it is read.
       LINGER-CLOSE.
           CALL 'shutdown' USING BY VALUE CONN-FD(WS-C)
                                 BY VALUE SHUT-WR
               RETURNING WS-RC
           SET CONN-CLOSING(WS-C) TO TRUE
           MOVE 0 TO CONN-IN-LEN(WS-C)
           COMPUTE CONN-DEADLINE(WS-C) = WS-NOW + LINGER-SECONDS
           MOVE EPOLL-CTL-MOD TO WS-CTL-OP
           MOVE CONN-FD(WS-C) TO WS-CTL-FD
           COMPUTE WS-CTL-EVENTS = EPOLLIN + EPOLLRDHUP
           MOVE WS-C TO WS-CTL-DATA
           PERFORM EPOLL-CTL.

       DRAIN-LINGER.
           CALL 'read' USING BY VALUE CONN-FD(WS-C)
                             BY REFERENCE WS-SCRATCH
                             BY VALUE WS-SCRATCH-LEN
               RETURNING WS-GOT
           IF WS-GOT = 0 OR (WS-GOT < 0 AND LK-ERRNO NOT = EAGAIN)
               PERFORM CLOSE-CONNECTION
           END-IF.

      *> Closing the socket also takes it out of the epoll set. The
      *> input buffer stays with the slot for the next connection.
       CLOSE-CONNECTION.
           IF CONN-FREE(WS-C)
               EXIT PARAGRAPH
           END-IF
           CALL 'close' USING BY VALUE CONN-FD(WS-C) RETURNING WS-RC
           IF CONN-OUT-PTR(WS-C) NOT = NULL
               FREE CONN-OUT-PTR(WS-C)
               SET CONN-OUT-PTR(WS-C) TO NULL
           END-IF
           MOVE 'F' TO CONN-STATE(WS-C)
           MOVE -1 TO CONN-FD(WS-C)
           MOVE 0 TO CONN-IN-LEN(WS-C)
           ADD 1 TO WS-RELEASE-TOP
           MOVE WS-C TO RELEASE-SLOT(WS-RELEASE-TOP)
           SUBTRACT 1 FROM WS-ACTIVE.

       RELEASE-SLOTS.
           PERFORM UNTIL WS-RELEASE-TOP = 0
               ADD 1 TO WS-FREE-TOP
               MOVE RELEASE-SLOT(WS-RELEASE-TOP)
                   TO FREE-SLOT(WS-FREE-TOP)
               SUBTRACT 1 FROM WS-RELEASE-TOP
           END-PERFORM.

      *> ---------------------------------------- signals, draining
       READ-SIGNALS.
           PERFORM FOREVER
               CALL 'read' USING BY VALUE WS-SIGFD
                                 BY REFERENCE WS-SIGINFO
                                 BY VALUE WS-SIGINFO-LEN
                   RETURNING WS-GOT
               IF WS-GOT < 128
                   EXIT PERFORM
               END-IF
               MOVE WS-SIGINFO(1:4) TO WS-U32-X
               EVALUATE WS-U32
                   WHEN SIGTERM
                   WHEN SIGINT
                   WHEN SIGQUIT
                   WHEN SIGHUP
                       IF WS-DRAINING = 'Y'
                           MOVE 'Y' TO WS-DONE
                       ELSE
                           PERFORM BEGIN-DRAIN
                       END-IF
               END-EVALUATE
           END-PERFORM.

      *> Stops accepting, closes idle keep-alive connections and lets
      *> the requests in flight finish, each answered with
      *> Connection: close.
       BEGIN-DRAIN.
           MOVE WS-C TO WS-SAVED-C
           MOVE 'Y' TO WS-DRAINING
           COMPUTE WS-DRAIN-DEADLINE = WS-NOW + OC-SHUTDOWN-TIMEOUT
           IF WS-LISTENING = 'Y'
               MOVE EPOLL-CTL-DEL TO WS-CTL-OP
               MOVE OC-LISTEN-FD TO WS-CTL-FD
               PERFORM EPOLL-CTL
           END-IF
           MOVE 'N' TO WS-LISTENING
           MOVE 0 TO WS-ACCEPT-PAUSED-UNTIL
           CALL 'close' USING BY VALUE OC-LISTEN-FD RETURNING WS-RC
           PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > WS-HIGH
               IF CONN-READING(WS-C) AND CONN-IN-LEN(WS-C) = 0
                   PERFORM CLOSE-CONNECTION
               END-IF
           END-PERFORM
           MOVE WS-SAVED-C TO WS-C.

      *> Once a second: the Date header, the accept pause, and every
      *> connection past its deadline. The clock counts whole
      *> seconds, so a timeout of n seconds ends between n and n + 1
      *> seconds after it starts.
       SWEEP.
           MOVE WS-NOW TO WS-LAST-SWEEP
           PERFORM REFRESH-DATE
           IF WS-ACCEPT-PAUSED-UNTIL > 0
              AND WS-NOW >= WS-ACCEPT-PAUSED-UNTIL
              AND WS-DRAINING = 'N'
               MOVE EPOLL-CTL-ADD TO WS-CTL-OP
               MOVE OC-LISTEN-FD TO WS-CTL-FD
               COMPUTE WS-CTL-EVENTS = EPOLLIN + EPOLLEXCLUSIVE
               MOVE 0 TO WS-CTL-DATA
               PERFORM EPOLL-CTL
               MOVE 'Y' TO WS-LISTENING
               MOVE 0 TO WS-ACCEPT-PAUSED-UNTIL
           END-IF
           PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > WS-HIGH
               IF NOT CONN-FREE(WS-C)
                  AND CONN-DEADLINE(WS-C) < WS-NOW
                   IF CONN-READING(WS-C) AND CONN-IN-LEN(WS-C) > 0
                       MOVE 408 TO WS-STATUS
                       PERFORM REJECT-REQUEST
                   ELSE
                       PERFORM CLOSE-CONNECTION
                   END-IF
               END-IF
           END-PERFORM.

      *> ------------------------------------------------ plumbing
       EPOLL-CTL.
           MOVE LOW-VALUES TO WS-EV
           MOVE WS-CTL-EVENTS TO WS-U32
           MOVE WS-U32-X TO WS-EV(1:4)
           MOVE WS-CTL-DATA TO WS-U64
           MOVE WS-U64-X TO WS-EV(WS-EV-DATA-AT:8)
           CALL 'epoll_ctl' USING BY VALUE WS-EPFD
                                  BY VALUE WS-CTL-OP
                                  BY VALUE WS-CTL-FD
                                  BY REFERENCE WS-EV
               RETURNING WS-RC.

       READ-CLOCK.
           CALL 'clock_gettime' USING BY VALUE CLOCK-MONOTONIC
                                      BY REFERENCE WS-TS
               RETURNING WS-RC
           MOVE TS-SEC TO WS-NOW.

      *> An IMF-fixdate, Fri, 04 Dec 2026 13:30:34 GMT, worked out
      *> from the epoch so the locale cannot rename the days.
       REFRESH-DATE.
           CALL 'clock_gettime' USING BY VALUE CLOCK-REALTIME
                                      BY REFERENCE WS-TS
               RETURNING WS-RC
           IF TS-SEC = WS-LAST-WALL
               EXIT PARAGRAPH
           END-IF
           MOVE TS-SEC TO WS-LAST-WALL
           DIVIDE TS-SEC BY 86400 GIVING WS-DAYS REMAINDER WS-SECS
           IF WS-EPOCH-DAY = 0
               COMPUTE WS-EPOCH-DAY =
                   FUNCTION INTEGER-OF-DATE(19700101)
           END-IF
           COMPUTE WS-YMD =
               FUNCTION DATE-OF-INTEGER(WS-EPOCH-DAY + WS-DAYS)
           COMPUTE WS-DOW = FUNCTION MOD(WS-DAYS + 4, 7)
           DIVIDE WS-SECS BY 3600 GIVING WS-HH REMAINDER WS-REM
           DIVIDE WS-REM BY 60 GIVING WS-MI REMAINDER WS-SS
           STRING WS-DAY-NAMES(WS-DOW * 3 + 1:3) ', '
                  YMD-DAY ' '
                  WS-MONTH-NAMES((YMD-MONTH - 1) * 3 + 1:3) ' '
                  YMD-YEAR ' ' WS-HH ':' WS-MI ':' WS-SS ' GMT'
                  DELIMITED BY SIZE INTO WS-DATE
           END-STRING.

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
