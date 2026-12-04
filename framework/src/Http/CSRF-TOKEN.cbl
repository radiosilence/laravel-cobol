      *> csrf_token() - this request's CSRF token: the one from its
      *> cookie, which VERIFY-CSRF-TOKEN has already read, or 32
      *> new bytes from getrandom(2), in hex. VERIFY-CSRF-TOKEN
      *> sends a new one back as a cookie.
      *>
      *>     CALL 'CSRF-TOKEN' USING WS-TOKEN
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSRF-TOKEN.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY CSRF-STATE.
       01  WS-RANDOM                  PIC X(32).
       01  WS-SIZE                    PIC S9(18) COMP-5 VALUE 32.
       01  WS-FLAGS                   PIC S9(9) COMP-5 VALUE 0.
       01  WS-GOT                     PIC S9(18) COMP-5.
       01  WS-HEX                     PIC X(16)
                                      VALUE '0123456789abcdef'.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-B                       PIC S9(9) COMP-5.
       01  WS-HI                      PIC S9(9) COMP-5.
       01  WS-LO                      PIC S9(9) COMP-5.

       LINKAGE SECTION.
       01  LK-TOKEN                   PIC X(64).

       PROCEDURE DIVISION USING LK-TOKEN.
       MAIN-LINE.
           IF CS-TOKEN = SPACES
               PERFORM ISSUE-TOKEN
           END-IF
           MOVE CS-TOKEN TO LK-TOKEN
           GOBACK.

      *> If getrandom fails, the token stays blank and the form it
      *> was for gets 419: no token beats a guessable one.
       ISSUE-TOKEN.
           CALL 'getrandom' USING BY REFERENCE WS-RANDOM
                                  BY VALUE WS-SIZE
                                  BY VALUE WS-FLAGS
               RETURNING WS-GOT
           IF WS-GOT NOT = 32
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 32
               COMPUTE WS-B = FUNCTION ORD(WS-RANDOM(WS-I:1)) - 1
               DIVIDE WS-B BY 16 GIVING WS-HI REMAINDER WS-LO
               MOVE WS-HEX(WS-HI + 1:1) TO CS-TOKEN(WS-I * 2 - 1:1)
               MOVE WS-HEX(WS-LO + 1:1) TO CS-TOKEN(WS-I * 2:1)
           END-PERFORM
           MOVE 'Y' TO CS-ISSUED.
