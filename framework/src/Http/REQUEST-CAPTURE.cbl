      *> Request::capture() - normalizes what HTTP-PARSER read: the
      *> method in uppercase, no trailing slash, the RACF user from
      *> its header, and the query string and form fields decoded
      *> into REQ-INPUT.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REQUEST-CAPTURE.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-LOWER                   PIC X(26)
               VALUE 'abcdefghijklmnopqrstuvwxyz'.
       01  WS-UPPER                   PIC X(26)
               VALUE 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.
       01  WS-HEX                     PIC X(16)
                                      VALUE '0123456789ABCDEF'.
       01  WS-LEN                     PIC S9(9) COMP-5.
       01  WS-SRC                     PIC X(4000).
       01  WS-SRC-LEN                 PIC S9(9) COMP-5.
       01  WS-PTR                     PIC S9(9) COMP-5.
       01  WS-PAIR                    PIC X(400).
       01  WS-RAW                     PIC X(200).
       01  WS-DECODED                 PIC X(200).
       01  WS-NAME                    PIC X(200).
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-O                       PIC S9(9) COMP-5.
       01  WS-RAW-LEN                 PIC S9(9) COMP-5.
       01  WS-HI                      PIC S9(9) COMP-5.
       01  WS-LO                      PIC S9(9) COMP-5.
       01  WS-CH                      PIC X.
       01  WS-CONTENT-TYPE            PIC X(100).

       LINKAGE SECTION.
       COPY REQUEST.

       PROCEDURE DIVISION USING REQUEST.
       MAIN-LINE.
           INSPECT REQ-METHOD CONVERTING WS-LOWER TO WS-UPPER
           PERFORM STRIP-TRAILING-SLASH

           CALL 'REQUEST-HEADER' USING REQUEST BY CONTENT 'X-RACF-USER'
                                       BY REFERENCE REQ-RACF-USER
           INSPECT REQ-RACF-USER CONVERTING WS-LOWER TO WS-UPPER

           MOVE 0 TO REQ-INPUT-COUNT
           IF REQ-QUERY NOT = SPACES
               MOVE REQ-QUERY TO WS-SRC
               MOVE FUNCTION LENGTH(FUNCTION TRIM(REQ-QUERY TRAILING))
                   TO WS-SRC-LEN
               PERFORM PARSE-PAIRS
           END-IF

      *>   Form fields, when the body is a form or does not say.
           IF REQ-BODY-LEN > 0
               CALL 'REQUEST-HEADER' USING REQUEST
                                     BY CONTENT 'CONTENT-TYPE'
                                     BY REFERENCE WS-CONTENT-TYPE
               INSPECT WS-CONTENT-TYPE
                   CONVERTING WS-UPPER TO WS-LOWER
               IF WS-CONTENT-TYPE = SPACES OR
                  WS-CONTENT-TYPE(1:33) =
                      'application/x-www-form-urlencoded'
                   MOVE REQ-BODY(1:REQ-BODY-LEN) TO WS-SRC
                   MOVE REQ-BODY-LEN TO WS-SRC-LEN
                   PERFORM PARSE-PAIRS
               END-IF
           END-IF
           GOBACK.

       STRIP-TRAILING-SLASH.
           MOVE FUNCTION LENGTH(FUNCTION TRIM(REQ-PATH TRAILING))
               TO WS-LEN
           IF WS-LEN > 1 AND REQ-PATH(WS-LEN:1) = '/'
               MOVE SPACE TO REQ-PATH(WS-LEN:1)
           END-IF.

      *> Parses a=b&c=d from WS-SRC(1:WS-SRC-LEN) into REQ-INPUT.
       PARSE-PAIRS.
           MOVE 1 TO WS-PTR
           PERFORM UNTIL WS-PTR > WS-SRC-LEN
                      OR REQ-INPUT-COUNT >= 20
               MOVE SPACES TO WS-PAIR WS-NAME WS-RAW
               UNSTRING WS-SRC(1:WS-SRC-LEN) DELIMITED BY '&'
                   INTO WS-PAIR WITH POINTER WS-PTR
               END-UNSTRING
               UNSTRING WS-PAIR DELIMITED BY '='
                   INTO WS-NAME WS-RAW
               END-UNSTRING
               IF WS-NAME NOT = SPACES
                   ADD 1 TO REQ-INPUT-COUNT
                   MOVE WS-RAW TO WS-PAIR
                   MOVE WS-NAME TO WS-RAW
                   PERFORM URL-DECODE
                   MOVE WS-DECODED TO REQ-INPUT-NAME(REQ-INPUT-COUNT)
                   MOVE WS-PAIR TO WS-RAW
                   PERFORM URL-DECODE
                   MOVE WS-DECODED
                       TO REQ-INPUT-VALUE(REQ-INPUT-COUNT)
               END-IF
           END-PERFORM.

       URL-DECODE.
           MOVE SPACES TO WS-DECODED
           IF WS-RAW = SPACES
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-RAW TRAILING))
               TO WS-RAW-LEN
           MOVE 1 TO WS-I
           MOVE 0 TO WS-O
           PERFORM UNTIL WS-I > WS-RAW-LEN
               ADD 1 TO WS-O
               EVALUATE TRUE
                   WHEN WS-RAW(WS-I:1) = '+'
                       MOVE SPACE TO WS-DECODED(WS-O:1)
                       ADD 1 TO WS-I
                   WHEN WS-RAW(WS-I:1) = '%'
                        AND WS-I + 2 <= WS-RAW-LEN
                       PERFORM DECODE-HEX
                   WHEN OTHER
                       MOVE WS-RAW(WS-I:1) TO WS-DECODED(WS-O:1)
                       ADD 1 TO WS-I
               END-EVALUATE
           END-PERFORM.

      *> %XX becomes its byte; a % not followed by two hex digits
      *> stays as it is.
       DECODE-HEX.
           MOVE 0 TO WS-HI WS-LO
           MOVE FUNCTION UPPER-CASE(WS-RAW(WS-I + 1:1)) TO WS-CH
           INSPECT WS-HEX TALLYING WS-HI
               FOR CHARACTERS BEFORE INITIAL WS-CH
           MOVE FUNCTION UPPER-CASE(WS-RAW(WS-I + 2:1)) TO WS-CH
           INSPECT WS-HEX TALLYING WS-LO
               FOR CHARACTERS BEFORE INITIAL WS-CH
           IF WS-HI > 15 OR WS-LO > 15
               MOVE '%' TO WS-DECODED(WS-O:1)
               ADD 1 TO WS-I
           ELSE
               MOVE FUNCTION CHAR(WS-HI * 16 + WS-LO + 1)
                   TO WS-DECODED(WS-O:1)
               ADD 3 TO WS-I
           END-IF.
