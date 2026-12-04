      *> json_encode() for one field: appends LK-VALUE, less its
      *> trailing spaces, to LK-BUF at LK-PTR as a JSON string: in
      *> quotes, with " and \ escaped and control characters as
      *> \u00XX. LK-PTR moves past it, as with STRING ... WITH
      *> POINTER. If it does not fit, nothing is written and LK-PTR
      *> becomes 0, which makes every later STRING overflow too.
      *>
      *>     CALL 'JSON-STRING' USING USER-NAME WS-JSON WS-PTR
       IDENTIFICATION DIVISION.
       PROGRAM-ID. JSON-STRING.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78  MAX-VALUE                  VALUE 1000.
       01  WS-HEX                     PIC X(16)
                                      VALUE '0123456789abcdef'.
       01  WS-ESC                     PIC X(6002).
       01  WS-OUT                     PIC S9(9) COMP-5.
       01  WS-LEN                     PIC S9(9) COMP-5.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-B                       PIC S9(9) COMP-5.
       01  WS-HI                      PIC S9(9) COMP-5.
       01  WS-LO                      PIC S9(9) COMP-5.
       01  WS-CH                      PIC X.

       LINKAGE SECTION.
       01  LK-VALUE                   PIC X ANY LENGTH.
       01  LK-BUF                     PIC X ANY LENGTH.
       01  LK-PTR                     PIC S9(9) COMP-5.

       PROCEDURE DIVISION USING LK-VALUE LK-BUF LK-PTR.
       MAIN-LINE.
           IF LK-PTR < 1
               GOBACK
           END-IF
           MOVE 0 TO WS-LEN
           IF LK-VALUE NOT = SPACES
               MOVE FUNCTION LENGTH(FUNCTION TRIM(LK-VALUE TRAILING))
                   TO WS-LEN
           END-IF
           IF WS-LEN > MAX-VALUE
               MOVE 0 TO LK-PTR
               GOBACK
           END-IF
           MOVE '"' TO WS-ESC(1:1)
           MOVE 1 TO WS-OUT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-LEN
               MOVE LK-VALUE(WS-I:1) TO WS-CH
               COMPUTE WS-B = FUNCTION ORD(WS-CH) - 1
               EVALUATE TRUE
                   WHEN WS-CH = '"' OR WS-CH = '\'
                       MOVE '\' TO WS-ESC(WS-OUT + 1:1)
                       MOVE WS-CH TO WS-ESC(WS-OUT + 2:1)
                       ADD 2 TO WS-OUT
                   WHEN WS-B < 32
                       DIVIDE WS-B BY 16 GIVING WS-HI REMAINDER WS-LO
                       MOVE '\u00' TO WS-ESC(WS-OUT + 1:4)
                       MOVE WS-HEX(WS-HI + 1:1) TO WS-ESC(WS-OUT + 5:1)
                       MOVE WS-HEX(WS-LO + 1:1) TO WS-ESC(WS-OUT + 6:1)
                       ADD 6 TO WS-OUT
                   WHEN OTHER
                       MOVE WS-CH TO WS-ESC(WS-OUT + 1:1)
                       ADD 1 TO WS-OUT
               END-EVALUATE
           END-PERFORM
           ADD 1 TO WS-OUT
           MOVE '"' TO WS-ESC(WS-OUT:1)
           IF LK-PTR + WS-OUT - 1 > FUNCTION LENGTH(LK-BUF)
               MOVE 0 TO LK-PTR
               GOBACK
           END-IF
           MOVE WS-ESC(1:WS-OUT) TO LK-BUF(LK-PTR:WS-OUT)
           ADD WS-OUT TO LK-PTR
           GOBACK.
