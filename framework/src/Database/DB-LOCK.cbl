      *> DB-LOCK - the tablespace lock. Berkeley DB, which holds the
      *> indexed files, does not lock between processes, and every
      *> Cobtane worker is a process, so a model holds flock(2) on
      *> <dataset>.lock for each operation: SHARED to read,
      *> EXCLUSIVE to write. Without it, two workers creating at
      *> once pick the same id, and one of the records is lost.
      *>
      *>   CALL 'DB-LOCK' USING WS-PATH BY CONTENT 'EXCLUSIVE'
      *>                        BY REFERENCE WS-LOCK-FD
      *>   ... OPEN, READ, WRITE, CLOSE ...
      *>   CALL 'DB-LOCK' USING WS-PATH BY CONTENT 'RELEASE'
      *>                        BY REFERENCE WS-LOCK-FD
      *>
      *> WS-LOCK-FD is -1 when the lock could not be taken.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. DB-LOCK.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY LIBC.
       01  WS-LOCK-PATH               PIC X(210).
       01  WS-OP                      PIC S9(9) COMP-5.
       01  WS-RC                      PIC S9(9) COMP-5.

       LINKAGE SECTION.
       01  LK-PATH                    PIC X ANY LENGTH.
       01  LK-MODE                    PIC X ANY LENGTH.
       01  LK-FD                      PIC S9(9) COMP-5.

       PROCEDURE DIVISION USING LK-PATH LK-MODE LK-FD.
       MAIN-LINE.
           IF LK-MODE = 'RELEASE'
               IF LK-FD >= 0
                   CALL 'close' USING BY VALUE LK-FD RETURNING WS-RC
               END-IF
               MOVE -1 TO LK-FD
               GOBACK
           END-IF
           MOVE SPACES TO WS-LOCK-PATH
           STRING LK-PATH DELIMITED BY SPACE
                  '.lock' X'00' DELIMITED BY SIZE
                  INTO WS-LOCK-PATH
           END-STRING
           CALL 'open' USING BY REFERENCE WS-LOCK-PATH
                             BY VALUE LOCK-FILE-FLAGS
                             BY VALUE LOCK-FILE-MODE
               RETURNING LK-FD
           IF LK-FD < 0
               MOVE -1 TO LK-FD
               GOBACK
           END-IF
           IF LK-MODE = 'EXCLUSIVE'
               MOVE LOCK-EX TO WS-OP
           ELSE
               MOVE LOCK-SH TO WS-OP
           END-IF
           CALL 'flock' USING BY VALUE LK-FD BY VALUE WS-OP
               RETURNING WS-RC
           IF WS-RC NOT = 0
               CALL 'close' USING BY VALUE LK-FD RETURNING WS-RC
               MOVE -1 TO LK-FD
           END-IF
           GOBACK.
