      *> $request->getUser() and getPassword(): the user and
      *> password of an Authorization: Basic header, decoded from
      *> base64. Both are blank if there is no such header, or it
      *> is not strict base64, or what it decodes to has no colon.
      *>
      *>     CALL 'REQUEST-CREDENTIALS' USING REQUEST
      *>                                BY REFERENCE WS-USER
      *>                                             WS-PASSWORD
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REQUEST-CREDENTIALS.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ALPHABET.
           05  FILLER                 PIC X(32)
                   VALUE 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdef'.
           05  FILLER                 PIC X(32)
                   VALUE 'ghijklmnopqrstuvwxyz0123456789+/'.
       01  WS-HEADER                  PIC X(512).
       01  WS-TEXT                    PIC X(512).
       01  WS-TEXT-LEN                PIC S9(9) COMP-5.
       01  WS-DECODED                 PIC X(384).
       01  WS-OUT                     PIC S9(9) COMP-5.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-J                       PIC S9(9) COMP-5.
       01  WS-PADS                    PIC S9(9) COMP-5.
       01  WS-COLON                   PIC S9(9) COMP-5.
       01  WS-OK                      PIC X.
       01  WS-CH                      PIC X.
       01  WS-SEXTET.
           05  WS-V OCCURS 4 TIMES    PIC S9(9) COMP-5.
       01  WS-BYTE                    PIC S9(9) COMP-5.

       LINKAGE SECTION.
       COPY REQUEST.
       01  LK-USER                    PIC X ANY LENGTH.
       01  LK-PASSWORD                PIC X ANY LENGTH.

       PROCEDURE DIVISION USING REQUEST LK-USER LK-PASSWORD.
       MAIN-LINE.
           MOVE SPACES TO LK-USER LK-PASSWORD
           CALL 'REQUEST-HEADER' USING REQUEST
                                       BY CONTENT 'AUTHORIZATION'
                                       BY REFERENCE WS-HEADER
           IF FUNCTION UPPER-CASE(WS-HEADER(1:6)) NOT = 'BASIC '
               GOBACK
           END-IF
           MOVE FUNCTION TRIM(WS-HEADER(7:)) TO WS-TEXT
           IF WS-TEXT = SPACES
               GOBACK
           END-IF
           MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-TEXT TRAILING))
               TO WS-TEXT-LEN
           IF FUNCTION MOD(WS-TEXT-LEN, 4) NOT = 0
               GOBACK
           END-IF
           PERFORM DECODE
           IF WS-OK = 'N' OR WS-OUT = 0
               GOBACK
           END-IF
           MOVE 0 TO WS-COLON
           INSPECT WS-DECODED(1:WS-OUT) TALLYING WS-COLON
               FOR CHARACTERS BEFORE INITIAL ':'
           IF WS-COLON >= WS-OUT
               GOBACK
           END-IF
           IF WS-COLON > 0
               MOVE WS-DECODED(1:WS-COLON) TO LK-USER
           END-IF
           IF WS-COLON + 1 < WS-OUT
               MOVE WS-DECODED(WS-COLON + 2:WS-OUT - WS-COLON - 1)
                   TO LK-PASSWORD
           END-IF
           GOBACK.

      *> Four characters make three bytes. '=' may only pad the
      *> last group, once or twice.
       DECODE.
           MOVE 'Y' TO WS-OK
           MOVE 0 TO WS-OUT
           PERFORM VARYING WS-I FROM 1 BY 4
                   UNTIL WS-I > WS-TEXT-LEN OR WS-OK = 'N'
               MOVE 0 TO WS-PADS
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 4
                   MOVE WS-TEXT(WS-I + WS-J - 1:1) TO WS-CH
                   MOVE 0 TO WS-V(WS-J)
                   IF WS-CH = '='
                       ADD 1 TO WS-PADS
                   ELSE
                       IF WS-PADS > 0
                           MOVE 'N' TO WS-OK
                       END-IF
                       INSPECT WS-ALPHABET TALLYING WS-V(WS-J)
                           FOR CHARACTERS BEFORE INITIAL WS-CH
                       IF WS-V(WS-J) > 63
                           MOVE 'N' TO WS-OK
                       END-IF
                   END-IF
               END-PERFORM
               IF WS-PADS > 2
                  OR (WS-PADS > 0 AND WS-I + 4 <= WS-TEXT-LEN)
                   MOVE 'N' TO WS-OK
               END-IF
               IF WS-OK = 'Y'
                   COMPUTE WS-BYTE = WS-V(1) * 4
                       + FUNCTION INTEGER-PART(WS-V(2) / 16)
                   PERFORM APPEND-BYTE
                   IF WS-PADS < 2
                       COMPUTE WS-BYTE =
                           FUNCTION MOD(WS-V(2), 16) * 16
                           + FUNCTION INTEGER-PART(WS-V(3) / 4)
                       PERFORM APPEND-BYTE
                   END-IF
                   IF WS-PADS < 1
                       COMPUTE WS-BYTE =
                           FUNCTION MOD(WS-V(3), 4) * 64 + WS-V(4)
                       PERFORM APPEND-BYTE
                   END-IF
               END-IF
           END-PERFORM.

       APPEND-BYTE.
           IF WS-OUT < LENGTH OF WS-DECODED
               ADD 1 TO WS-OUT
               MOVE FUNCTION CHAR(WS-BYTE + 1) TO WS-DECODED(WS-OUT:1)
           ELSE
               MOVE 'N' TO WS-OK
           END-IF.
