      *> Dotenv - copies .env into the process environment. A
      *> variable the environment already sets is left alone, so
      *> docker run -e wins over the file.
      *>
      *> It remembers which variables came from the file, so running
      *> it again, as the Cobtane master does on SIGHUP, picks up
      *> edits and removals without touching the rest.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. LOAD-ENVIRONMENT.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT OPTIONAL ENV-FILE ASSIGN TO '.env'
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.

       DATA DIVISION.
       FILE SECTION.
       FD  ENV-FILE.
       01  ENV-LINE                   PIC X(500).

       WORKING-STORAGE SECTION.
       78  MAX-KEYS                   VALUE 100.
       01  WS-FS                      PIC XX.
       01  WS-EOF                     PIC X.
       01  WS-RC                      PIC S9(9) COMP-5.
       01  WS-EQ                      PIC S9(9) COMP-5.
       01  WS-LEN                     PIC S9(9) COMP-5.
       01  WS-K                       PIC S9(9) COMP-5.
       01  WS-KEY                     PIC X(100).
       01  WS-VALUE                   PIC X(400).
       01  WS-CURRENT                 PIC X(400).
       01  WS-KEY-Z                   PIC X(101).
       01  WS-VALUE-Z                 PIC X(401).
      *> The variables this program set, and whether this pass
      *> found each of them in the file again.
       01  WS-OWNED-COUNT             PIC S9(9) COMP-5 VALUE 0.
       01  WS-OWNED-TABLE.
           05  WS-OWNED OCCURS 100 TIMES.
               10  OWNED-KEY          PIC X(100).
               10  OWNED-SEEN         PIC X.

       PROCEDURE DIVISION.
       MAIN-LINE.
           PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > WS-OWNED-COUNT
               MOVE 'N' TO OWNED-SEEN(WS-K)
           END-PERFORM
      *>   A missing OPTIONAL file opens with status 05 and reads as
      *>   empty; it still has to be closed.
           OPEN INPUT ENV-FILE
           IF WS-FS = '00' OR WS-FS = '05'
               MOVE 'N' TO WS-EOF
               PERFORM UNTIL WS-EOF = 'Y'
                   READ ENV-FILE
                       AT END MOVE 'Y' TO WS-EOF
                       NOT AT END PERFORM PARSE-LINE
                   END-READ
               END-PERFORM
               CLOSE ENV-FILE
           END-IF
           PERFORM FORGET-REMOVED
           GOBACK.

       PARSE-LINE.
           IF ENV-LINE(1:1) = '#' OR ENV-LINE = SPACES
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-EQ
           INSPECT ENV-LINE TALLYING WS-EQ
               FOR CHARACTERS BEFORE INITIAL '='
           IF WS-EQ = 0 OR WS-EQ >= 100
               EXIT PARAGRAPH
           END-IF
           MOVE ENV-LINE(1:WS-EQ) TO WS-KEY
           MOVE ENV-LINE(WS-EQ + 2:) TO WS-VALUE
      *>   Strip "quotes", like a real framework.
           IF WS-VALUE(1:1) = '"'
               MOVE ENV-LINE(WS-EQ + 3:) TO WS-VALUE
               MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-VALUE TRAILING))
                   TO WS-LEN
               IF WS-VALUE(WS-LEN:1) = '"'
                   MOVE SPACE TO WS-VALUE(WS-LEN:1)
               END-IF
           END-IF

           PERFORM FIND-OWNED
           IF WS-K > WS-OWNED-COUNT
               MOVE SPACES TO WS-CURRENT
               DISPLAY WS-KEY UPON ENVIRONMENT-NAME
               ACCEPT WS-CURRENT FROM ENVIRONMENT-VALUE
               IF WS-CURRENT NOT = SPACES
                  OR WS-OWNED-COUNT >= MAX-KEYS
                   EXIT PARAGRAPH
               END-IF
               ADD 1 TO WS-OWNED-COUNT
               MOVE WS-KEY TO OWNED-KEY(WS-OWNED-COUNT)
           END-IF
           MOVE 'Y' TO OWNED-SEEN(WS-K)

           MOVE SPACES TO WS-KEY-Z WS-VALUE-Z
           STRING WS-KEY DELIMITED BY SPACE X'00' DELIMITED BY SIZE
               INTO WS-KEY-Z
           END-STRING
           IF WS-VALUE = SPACES
               MOVE X'00' TO WS-VALUE-Z(1:1)
           ELSE
               STRING FUNCTION TRIM(WS-VALUE TRAILING) X'00'
                   DELIMITED BY SIZE INTO WS-VALUE-Z
               END-STRING
           END-IF
           CALL 'setenv' USING BY REFERENCE WS-KEY-Z
                               BY REFERENCE WS-VALUE-Z
                               BY VALUE 1
               RETURNING WS-RC.

      *> Leaves WS-K at the entry for WS-KEY, or past the end.
       FIND-OWNED.
           PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > WS-OWNED-COUNT
                      OR OWNED-KEY(WS-K) = WS-KEY
           END-PERFORM.

      *> A variable this program set that is no longer in the file
      *> is unset. The table is compacted as it goes.
       FORGET-REMOVED.
           MOVE 1 TO WS-K
           PERFORM UNTIL WS-K > WS-OWNED-COUNT
               IF OWNED-SEEN(WS-K) = 'Y'
                   ADD 1 TO WS-K
               ELSE
                   MOVE SPACES TO WS-KEY-Z
                   STRING OWNED-KEY(WS-K) DELIMITED BY SPACE
                          X'00' DELIMITED BY SIZE INTO WS-KEY-Z
                   END-STRING
                   CALL 'unsetenv' USING BY REFERENCE WS-KEY-Z
                       RETURNING WS-RC
                   MOVE WS-OWNED(WS-OWNED-COUNT) TO WS-OWNED(WS-K)
                   SUBTRACT 1 FROM WS-OWNED-COUNT
               END-IF
           END-PERFORM.
