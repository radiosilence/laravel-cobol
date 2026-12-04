      *> view(...)->with('KEY', $value)
       IDENTIFICATION DIVISION.
       PROGRAM-ID. VIEW-SET.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-KEY                     PIC X(30).
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-LEN                     PIC S9(9) COMP-5.

       LINKAGE SECTION.
       COPY VIEW-DATA.
       01  LK-KEY                     PIC X ANY LENGTH.
       01  LK-VALUE                   PIC X ANY LENGTH.

       PROCEDURE DIVISION USING VIEW-DATA LK-KEY LK-VALUE.
       MAIN-LINE.
           MOVE LK-KEY TO WS-KEY
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > VD-COUNT OR VD-KEY(WS-I) = WS-KEY
           END-PERFORM
           IF WS-I > VD-COUNT
               IF VD-COUNT >= 20
                   GOBACK
               END-IF
               ADD 1 TO VD-COUNT
               MOVE WS-KEY TO VD-KEY(VD-COUNT)
           END-IF

      *>   Only the value itself is copied: the 16 000 bytes behind
      *>   it are never padded with spaces, and never read.
           MOVE 0 TO WS-LEN
           IF LK-VALUE NOT = SPACES
               MOVE FUNCTION LENGTH(FUNCTION TRIM(LK-VALUE TRAILING))
                   TO WS-LEN
           END-IF
           IF WS-LEN > LENGTH OF VD-VALUE(WS-I)
               MOVE LENGTH OF VD-VALUE(WS-I) TO WS-LEN
           END-IF
           MOVE WS-LEN TO VD-LEN(WS-I)
           IF WS-LEN > 0
               MOVE LK-VALUE(1:WS-LEN) TO VD-VALUE(WS-I)(1:WS-LEN)
           END-IF
           GOBACK.
