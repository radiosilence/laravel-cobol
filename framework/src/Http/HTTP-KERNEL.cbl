      *> Illuminate\Foundation\Http\Kernel - dispatches a request
      *> and writes its SYSOUT line. BOOTSTRAP has already run.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HTTP-KERNEL.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *> O_WRONLY + O_CREAT + O_APPEND + O_CLOEXEC, and mode 0644.
       78  LOG-OPEN-FLAGS             VALUE 525377.
       78  LOG-MODE                   VALUE 420.
       01  WS-LOG-PATH                PIC X(24)
                                      VALUE 'storage/logs/SYSOUT.log'.
       01  WS-LOG-FD                  PIC S9(9) COMP-5 VALUE -1.
       01  WS-LINE                    PIC X(300).
       01  WS-LEN                     PIC S9(18) COMP-5.
       01  WS-PTR                     PIC S9(9) COMP-5.
       01  WS-RC                      PIC S9(9) COMP-5.
       01  WS-NOW                     PIC X(21).
       COPY CSRF-STATE.

       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.

       PROCEDURE DIVISION USING REQUEST RESPONSE.
       MAIN-LINE.
           MOVE SPACES TO CS-TOKEN
           MOVE 'N' TO CS-ISSUED
           MOVE 200 TO RES-STATUS
           MOVE 'text/html; charset=utf-8' TO RES-CONTENT-TYPE
           MOVE 0 TO RES-HEADER-COUNT RES-BODY-LEN
           CALL 'ROUTER' USING REQUEST RESPONSE
           PERFORM WRITE-SYSOUT
           GOBACK.

      *> One write() per line on a file opened for appending, so the
      *> lines of several workers interleave whole.
       WRITE-SYSOUT.
           IF WS-LOG-FD = -1
               MOVE X'00' TO WS-LOG-PATH(24:1)
               CALL 'open' USING BY REFERENCE WS-LOG-PATH
                                 BY VALUE LOG-OPEN-FLAGS
                                 BY VALUE LOG-MODE
                   RETURNING WS-LOG-FD
               IF WS-LOG-FD < 0
                   MOVE -2 TO WS-LOG-FD
               END-IF
           END-IF
           IF WS-LOG-FD < 0
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE 1 TO WS-PTR
           STRING 'IEF403I LARAVEL '
                  WS-NOW(1:4) '-' WS-NOW(5:2) '-' WS-NOW(7:2)
                  ' ' WS-NOW(9:2) ':' WS-NOW(11:2) ':' WS-NOW(13:2)
                  ' ' FUNCTION TRIM(REQ-METHOD)
                  ' ' FUNCTION TRIM(REQ-PATH)
                  ' RC=' RES-STATUS X'0A'
                  DELIMITED BY SIZE INTO WS-LINE WITH POINTER WS-PTR
           END-STRING
           COMPUTE WS-LEN = WS-PTR - 1
           CALL 'write' USING BY VALUE WS-LOG-FD
                              BY REFERENCE WS-LINE
                              BY VALUE WS-LEN
               RETURNING WS-RC.
