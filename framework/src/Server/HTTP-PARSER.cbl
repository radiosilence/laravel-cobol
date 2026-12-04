      *> Parses one HTTP/1.x request from the front of a buffer
      *> into REQUEST. Answers INCOMPLETE until the request line,
      *> headers and body have all arrived, ERROR with a status when
      *> the request is malformed or too big, and COMPLETE with the
      *> number of bytes it used.
      *>
      *> Strict where the RFC lets a server be: CRLF line endings
      *> only, no line folding, and Content-Length together with
      *> Transfer-Encoding is refused, so a proxy in front cannot
      *> disagree with us about where a request ends.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HTTP-PARSER.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
      *>   RFC 9110 token characters, for methods and header names.
           CLASS TCHAR IS '!' '#' THRU '''' '*' '+' '-' '.'
                          '0' THRU '9' 'A' THRU 'Z' '^' '_' '`'
                          'a' THRU 'z' '|' '~'
           CLASS TARGET-CHAR IS '!' THRU '~'
           CLASS FIELD-CHAR IS X'09' ' ' THRU '~' X'80' THRU X'FF'
           CLASS HEX-CHAR IS '0' THRU '9' 'A' THRU 'F'
                             'a' THRU 'f'.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78  MAX-HEADER-BYTES           VALUE 8192.
       78  MAX-BODY                   VALUE 4000.
       78  MAX-TARGET                 VALUE 1400.
       01  WS-PGM-CAPTURE             PIC X(30)
                                      VALUE 'REQUEST-CAPTURE'.
       01  WS-CRLF                    PIC XX VALUE X'0D0A'.
       01  WS-CRLF2                   PIC X(4) VALUE X'0D0A0D0A'.
       01  WS-LOWER                   PIC X(26)
               VALUE 'abcdefghijklmnopqrstuvwxyz'.
       01  WS-UPPER-ALPHA             PIC X(26)
               VALUE 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.
       01  WS-HEX                     PIC X(16)
                                      VALUE '0123456789ABCDEF'.

       01  WS-START                   PIC S9(9) COMP-5.
       01  WS-AVAIL                   PIC S9(9) COMP-5.
       01  WS-T                       PIC S9(9) COMP-5.
       01  WS-HDR-END                 PIC S9(9) COMP-5.
       01  WS-BODY-AT                 PIC S9(9) COMP-5.
       01  WS-POS                     PIC S9(9) COMP-5.
       01  WS-LL                      PIC S9(9) COMP-5.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-H                       PIC S9(9) COMP-5.

       01  WS-METHOD                  PIC X(16).
       01  WS-TARGET                  PIC X(1400).
       01  WS-VERSION                 PIC X(16).
       01  WS-SCHEME                  PIC X(8).
       01  WS-M-LEN                   PIC S9(9) COMP-5.
       01  WS-T-LEN                   PIC S9(9) COMP-5.
       01  WS-V-LEN                   PIC S9(9) COMP-5.
       01  WS-FIELDS                  PIC S9(9) COMP-5.
       01  WS-PATH-AT                 PIC S9(9) COMP-5.
       01  WS-REST-LEN                PIC S9(9) COMP-5.
       01  WS-PATH-LEN                PIC S9(9) COMP-5.
       01  WS-QUERY-LEN               PIC S9(9) COMP-5.

       01  WS-COLON                   PIC S9(9) COMP-5.
       01  WS-VAL-AT                  PIC S9(9) COMP-5.
       01  WS-VAL-LEN                 PIC S9(9) COMP-5.
       01  WS-UPPER                   PIC X(512).
       01  WS-TALLY                   PIC S9(9) COMP-5.
       01  WS-CL                      PIC S9(9) COMP-5.
       01  WS-SIZE                    PIC S9(9) COMP-5.
       01  WS-DIGIT                   PIC S9(9) COMP-5.
       01  WS-DIGITS                  PIC S9(9) COMP-5.
       01  WS-CH                      PIC X.
       01  WS-CHUNKED                 PIC X.
       01  WS-CONN-CLOSE              PIC X.
       01  WS-CONN-KEEP               PIC X.
       01  WS-HOSTS                   PIC S9(9) COMP-5.

       LINKAGE SECTION.
       01  LK-BUF                     PIC X(16384).
       01  LK-LEN                     PIC S9(9) COMP-5.
       COPY HTTP-EXCHANGE.
       COPY REQUEST.

       PROCEDURE DIVISION USING LK-BUF LK-LEN HTTP-EXCHANGE REQUEST.
       MAIN-LINE.
           SET HX-INCOMPLETE TO TRUE
           MOVE 0 TO HX-CONSUMED
           MOVE 'N' TO HX-KEEP-ALIVE HX-HEAD HX-EXPECT-CONTINUE
           MOVE 1 TO HX-MINOR-VERSION

      *>   Clients may send empty lines between requests. Only CRLF
      *>   counts: a bare CR or LF is left for the request line to
      *>   refuse.
           MOVE 1 TO WS-START
           PERFORM UNTIL WS-START >= LK-LEN
                   OR LK-BUF(WS-START:2) NOT = WS-CRLF
               ADD 2 TO WS-START
           END-PERFORM
           IF WS-START > LK-LEN
               GOBACK
           END-IF

           COMPUTE WS-AVAIL = LK-LEN - WS-START + 1
           MOVE 0 TO WS-T
           INSPECT LK-BUF(WS-START:WS-AVAIL) TALLYING WS-T
               FOR CHARACTERS BEFORE INITIAL WS-CRLF2
           IF WS-T >= WS-AVAIL
               IF WS-AVAIL >= MAX-HEADER-BYTES
                   MOVE 431 TO HX-ERROR-STATUS
                   PERFORM REFUSE
               END-IF
               GOBACK
           END-IF
           IF WS-T + 4 > MAX-HEADER-BYTES
               MOVE 431 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           COMPUTE WS-HDR-END = WS-START + WS-T
           COMPUTE WS-BODY-AT = WS-HDR-END + 4

           MOVE SPACES TO REQ-METHOD REQ-PATH REQ-QUERY
                          REQ-RACF-USER REQ-ACTION
           MOVE 0 TO REQ-PARAM-COUNT REQ-INPUT-COUNT REQ-HEADER-COUNT
           PERFORM PARSE-REQUEST-LINE
           PERFORM PARSE-HEADERS
           PERFORM CHECK-FRAMING
           PERFORM READ-BODY
           CALL WS-PGM-CAPTURE USING REQUEST
           SET HX-COMPLETE TO TRUE
           GOBACK.

       REFUSE.
           SET HX-ERROR TO TRUE
           GOBACK.

      *> --------------------------------------------- request line
       PARSE-REQUEST-LINE.
           COMPUTE WS-AVAIL = WS-HDR-END - WS-START + 2
           MOVE 0 TO WS-LL
           INSPECT LK-BUF(WS-START:WS-AVAIL) TALLYING WS-LL
               FOR CHARACTERS BEFORE INITIAL WS-CRLF
           MOVE SPACES TO WS-METHOD WS-TARGET WS-VERSION
           MOVE 0 TO WS-M-LEN WS-T-LEN WS-V-LEN WS-FIELDS
           MOVE 400 TO HX-ERROR-STATUS
           UNSTRING LK-BUF(WS-START:WS-LL) DELIMITED BY ' '
               INTO WS-METHOD  COUNT IN WS-M-LEN
                    WS-TARGET  COUNT IN WS-T-LEN
                    WS-VERSION COUNT IN WS-V-LEN
               TALLYING IN WS-FIELDS
               ON OVERFLOW
                   PERFORM REFUSE
           END-UNSTRING
           IF WS-FIELDS NOT = 3
              OR WS-M-LEN = 0 OR WS-T-LEN = 0 OR WS-V-LEN = 0
               PERFORM REFUSE
           END-IF

           IF WS-M-LEN > 8
               MOVE 501 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           IF WS-METHOD(1:WS-M-LEN) IS NOT TCHAR
               PERFORM REFUSE
           END-IF

           EVALUATE TRUE
               WHEN WS-V-LEN = 8 AND WS-VERSION(1:8) = 'HTTP/1.1'
                   MOVE 1 TO HX-MINOR-VERSION
               WHEN WS-V-LEN = 8 AND WS-VERSION(1:8) = 'HTTP/1.0'
                   MOVE 0 TO HX-MINOR-VERSION
               WHEN WS-VERSION(1:5) = 'HTTP/'
                   MOVE 505 TO HX-ERROR-STATUS
                   PERFORM REFUSE
               WHEN OTHER
                   PERFORM REFUSE
           END-EVALUATE

           IF WS-T-LEN > MAX-TARGET
               MOVE 414 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           IF WS-TARGET(1:WS-T-LEN) IS NOT TARGET-CHAR
               PERFORM REFUSE
           END-IF
           PERFORM LOCATE-PATH

           COMPUTE WS-REST-LEN = WS-T-LEN - WS-PATH-AT + 1
           MOVE 0 TO WS-PATH-LEN
           IF WS-REST-LEN > 0
               INSPECT WS-TARGET(WS-PATH-AT:WS-REST-LEN)
                   TALLYING WS-PATH-LEN
                   FOR CHARACTERS BEFORE INITIAL '?'
           END-IF
           COMPUTE WS-QUERY-LEN = WS-REST-LEN - WS-PATH-LEN - 1
           MOVE 414 TO HX-ERROR-STATUS
           IF WS-PATH-LEN > LENGTH OF REQ-PATH
              OR WS-QUERY-LEN > LENGTH OF REQ-QUERY
               PERFORM REFUSE
           END-IF
           MOVE 400 TO HX-ERROR-STATUS
           IF WS-PATH-LEN > 0
               MOVE WS-TARGET(WS-PATH-AT:WS-PATH-LEN) TO REQ-PATH
           ELSE
               MOVE '/' TO REQ-PATH
           END-IF
           IF WS-QUERY-LEN > 0
               MOVE WS-TARGET(WS-PATH-AT + WS-PATH-LEN + 1:
                              WS-QUERY-LEN)
                   TO REQ-QUERY
           END-IF

      *>   HEAD is GET without the body, as Laravel routes it.
           IF WS-METHOD(1:WS-M-LEN) = 'HEAD'
               MOVE 'GET' TO REQ-METHOD
               MOVE 'Y' TO HX-HEAD
           ELSE
               MOVE WS-METHOD(1:WS-M-LEN) TO REQ-METHOD
           END-IF.

      *> origin-form (/path?query) is what clients and proxies send.
      *> absolute-form (http://host/path) must be accepted too.
       LOCATE-PATH.
           MOVE 1 TO WS-PATH-AT
           IF WS-TARGET(1:1) = '/'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-TARGET(1:8) TO WS-SCHEME
           INSPECT WS-SCHEME CONVERTING WS-LOWER TO WS-UPPER-ALPHA
           EVALUATE TRUE
               WHEN WS-SCHEME(1:7) = 'HTTP://'
                   MOVE 8 TO WS-PATH-AT
               WHEN WS-SCHEME = 'HTTPS://'
                   MOVE 9 TO WS-PATH-AT
               WHEN WS-T-LEN = 1 AND WS-TARGET(1:1) = '*'
                   EXIT PARAGRAPH
               WHEN OTHER
                   PERFORM REFUSE
           END-EVALUATE
           IF WS-PATH-AT > WS-T-LEN
               PERFORM REFUSE
           END-IF
           COMPUTE WS-REST-LEN = WS-T-LEN - WS-PATH-AT + 1
           MOVE 0 TO WS-I
           INSPECT WS-TARGET(WS-PATH-AT:WS-REST-LEN) TALLYING WS-I
               FOR CHARACTERS BEFORE INITIAL '/'
           ADD WS-I TO WS-PATH-AT.

      *> -------------------------------------------------- headers
       PARSE-HEADERS.
           MOVE -1 TO WS-CL
           MOVE 'N' TO WS-CHUNKED WS-CONN-CLOSE WS-CONN-KEEP
           MOVE 0 TO WS-HOSTS
           COMPUTE WS-POS = WS-START + WS-LL + 2
           PERFORM UNTIL WS-POS > WS-HDR-END
               COMPUTE WS-AVAIL = WS-HDR-END - WS-POS + 2
               MOVE 0 TO WS-LL
               INSPECT LK-BUF(WS-POS:WS-AVAIL) TALLYING WS-LL
                   FOR CHARACTERS BEFORE INITIAL WS-CRLF
               PERFORM PARSE-HEADER-LINE
               COMPUTE WS-POS = WS-POS + WS-LL + 2
           END-PERFORM.

       PARSE-HEADER-LINE.
           MOVE 400 TO HX-ERROR-STATUS
      *>   A line starting with whitespace is obsolete line folding.
           IF WS-LL = 0 OR LK-BUF(WS-POS:1) = ' '
                        OR LK-BUF(WS-POS:1) = X'09'
               PERFORM REFUSE
           END-IF
           MOVE 0 TO WS-COLON
           INSPECT LK-BUF(WS-POS:WS-LL) TALLYING WS-COLON
               FOR CHARACTERS BEFORE INITIAL ':'
           IF WS-COLON = 0 OR WS-COLON >= WS-LL
               PERFORM REFUSE
           END-IF
           IF LK-BUF(WS-POS:WS-COLON) IS NOT TCHAR
               PERFORM REFUSE
           END-IF

           COMPUTE WS-VAL-AT = WS-POS + WS-COLON + 1
           COMPUTE WS-VAL-LEN = WS-LL - WS-COLON - 1
           PERFORM UNTIL WS-VAL-LEN = 0
                   OR (LK-BUF(WS-VAL-AT:1) NOT = ' '
                       AND LK-BUF(WS-VAL-AT:1) NOT = X'09')
               ADD 1 TO WS-VAL-AT
               SUBTRACT 1 FROM WS-VAL-LEN
           END-PERFORM
           PERFORM UNTIL WS-VAL-LEN = 0
                   OR (LK-BUF(WS-VAL-AT + WS-VAL-LEN - 1:1) NOT = ' '
                   AND LK-BUF(WS-VAL-AT + WS-VAL-LEN - 1:1)
                       NOT = X'09')
               SUBTRACT 1 FROM WS-VAL-LEN
           END-PERFORM
           IF WS-VAL-LEN > 0
               IF LK-BUF(WS-VAL-AT:WS-VAL-LEN) IS NOT FIELD-CHAR
                   PERFORM REFUSE
               END-IF
           END-IF

           MOVE 431 TO HX-ERROR-STATUS
           IF WS-COLON > LENGTH OF REQ-HEADER-NAME(1)
              OR WS-VAL-LEN > LENGTH OF REQ-HEADER-VALUE(1)
              OR REQ-HEADER-COUNT >= 32
               PERFORM REFUSE
           END-IF
           ADD 1 TO REQ-HEADER-COUNT
           MOVE REQ-HEADER-COUNT TO WS-H
           MOVE LK-BUF(WS-POS:WS-COLON) TO REQ-HEADER-NAME(WS-H)
           INSPECT REQ-HEADER-NAME(WS-H)
               CONVERTING WS-LOWER TO WS-UPPER-ALPHA
           IF WS-VAL-LEN > 0
               MOVE LK-BUF(WS-VAL-AT:WS-VAL-LEN)
                   TO REQ-HEADER-VALUE(WS-H)
           ELSE
               MOVE SPACES TO REQ-HEADER-VALUE(WS-H)
           END-IF
           MOVE 400 TO HX-ERROR-STATUS
           EVALUATE REQ-HEADER-NAME(WS-H)
               WHEN 'CONTENT-LENGTH'
                   PERFORM READ-CONTENT-LENGTH
               WHEN 'TRANSFER-ENCODING'
                   PERFORM READ-TRANSFER-ENCODING
               WHEN 'CONNECTION'
                   PERFORM READ-CONNECTION
               WHEN 'HOST'
                   ADD 1 TO WS-HOSTS
               WHEN 'EXPECT'
                   PERFORM READ-EXPECT
           END-EVALUATE.

       READ-CONTENT-LENGTH.
           IF WS-VAL-LEN = 0
               PERFORM REFUSE
           END-IF
           IF LK-BUF(WS-VAL-AT:WS-VAL-LEN) IS NOT NUMERIC
               PERFORM REFUSE
           END-IF
           IF WS-VAL-LEN > 9
               MOVE 413 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           MOVE 0 TO WS-SIZE
           PERFORM VARYING WS-I FROM WS-VAL-AT BY 1
                   UNTIL WS-I >= WS-VAL-AT + WS-VAL-LEN
               COMPUTE WS-SIZE = WS-SIZE * 10
                   + FUNCTION ORD(LK-BUF(WS-I:1)) - 49
           END-PERFORM
           IF WS-CL >= 0 AND WS-CL NOT = WS-SIZE
               PERFORM REFUSE
           END-IF
           MOVE WS-SIZE TO WS-CL.

       READ-TRANSFER-ENCODING.
           PERFORM UPPERCASE-VALUE
           IF WS-CHUNKED = 'Y'
               PERFORM REFUSE
           END-IF
           IF WS-UPPER NOT = 'CHUNKED'
               MOVE 501 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           MOVE 'Y' TO WS-CHUNKED.

       READ-CONNECTION.
           PERFORM UPPERCASE-VALUE
           MOVE 0 TO WS-TALLY
           INSPECT WS-UPPER TALLYING WS-TALLY FOR ALL 'CLOSE'
           IF WS-TALLY > 0
               MOVE 'Y' TO WS-CONN-CLOSE
           END-IF
           MOVE 0 TO WS-TALLY
           INSPECT WS-UPPER TALLYING WS-TALLY FOR ALL 'KEEP-ALIVE'
           IF WS-TALLY > 0
               MOVE 'Y' TO WS-CONN-KEEP
           END-IF.

       READ-EXPECT.
           PERFORM UPPERCASE-VALUE
           IF WS-UPPER NOT = '100-CONTINUE'
               MOVE 417 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           MOVE 'Y' TO HX-EXPECT-CONTINUE.

       UPPERCASE-VALUE.
           MOVE SPACES TO WS-UPPER
           IF WS-VAL-LEN > 0
               MOVE LK-BUF(WS-VAL-AT:WS-VAL-LEN) TO WS-UPPER
               INSPECT WS-UPPER CONVERTING WS-LOWER TO WS-UPPER-ALPHA
           END-IF.

      *> ---------------------------------------------- framing, body
       CHECK-FRAMING.
           MOVE 400 TO HX-ERROR-STATUS
           IF WS-CHUNKED = 'Y'
              AND (WS-CL >= 0 OR HX-MINOR-VERSION = 0)
               PERFORM REFUSE
           END-IF
           IF WS-HOSTS > 1
              OR (HX-MINOR-VERSION = 1 AND WS-HOSTS = 0)
               PERFORM REFUSE
           END-IF
           IF WS-CL > MAX-BODY
               MOVE 413 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           IF HX-MINOR-VERSION = 1
               IF WS-CONN-CLOSE = 'N'
                   MOVE 'Y' TO HX-KEEP-ALIVE
               END-IF
           ELSE
               IF WS-CONN-KEEP = 'Y' AND WS-CONN-CLOSE = 'N'
                   MOVE 'Y' TO HX-KEEP-ALIVE
               END-IF
           END-IF.

       READ-BODY.
           MOVE 0 TO REQ-BODY-LEN
           IF WS-CHUNKED = 'Y'
               MOVE SPACES TO REQ-BODY
               PERFORM READ-CHUNKED-BODY
               EXIT PARAGRAPH
           END-IF
           IF WS-CL <= 0
               MOVE SPACES TO REQ-BODY
               COMPUTE HX-CONSUMED = WS-BODY-AT - 1
               EXIT PARAGRAPH
           END-IF
           IF LK-LEN - WS-BODY-AT + 1 < WS-CL
               GOBACK
           END-IF
           MOVE LK-BUF(WS-BODY-AT:WS-CL) TO REQ-BODY
           MOVE WS-CL TO REQ-BODY-LEN
           COMPUTE HX-CONSUMED = WS-BODY-AT + WS-CL - 1.

      *> chunk = hex-size [;extensions] CRLF data CRLF, ending with a
      *> zero-size chunk, optional trailer lines and an empty line.
       READ-CHUNKED-BODY.
           MOVE WS-BODY-AT TO WS-POS
           PERFORM FOREVER
               PERFORM FIND-LINE
               PERFORM READ-CHUNK-SIZE
               COMPUTE WS-POS = WS-POS + WS-LL + 2
               IF WS-SIZE = 0
                   PERFORM SKIP-TRAILERS
                   EXIT PERFORM
               END-IF
               IF REQ-BODY-LEN + WS-SIZE > MAX-BODY
                   MOVE 413 TO HX-ERROR-STATUS
                   PERFORM REFUSE
               END-IF
               IF LK-LEN - WS-POS + 1 < WS-SIZE + 2
                   PERFORM CHUNK-INCOMPLETE
               END-IF
               MOVE LK-BUF(WS-POS:WS-SIZE)
                   TO REQ-BODY(REQ-BODY-LEN + 1:WS-SIZE)
               ADD WS-SIZE TO REQ-BODY-LEN
               IF LK-BUF(WS-POS + WS-SIZE:2) NOT = WS-CRLF
                   PERFORM REFUSE
               END-IF
               COMPUTE WS-POS = WS-POS + WS-SIZE + 2
           END-PERFORM.

      *> Sets WS-LL to the length of the line at WS-POS, or answers
      *> INCOMPLETE when its CRLF has not arrived.
       FIND-LINE.
           COMPUTE WS-AVAIL = LK-LEN - WS-POS + 1
           IF WS-AVAIL < 2
               PERFORM CHUNK-INCOMPLETE
           END-IF
           MOVE 0 TO WS-LL
           INSPECT LK-BUF(WS-POS:WS-AVAIL) TALLYING WS-LL
               FOR CHARACTERS BEFORE INITIAL WS-CRLF
           IF WS-LL >= WS-AVAIL
               PERFORM CHUNK-INCOMPLETE
           END-IF.

      *> A full buffer that still holds no whole request will never
      *> hold one.
       CHUNK-INCOMPLETE.
           IF LK-LEN >= LENGTH OF LK-BUF
               MOVE 413 TO HX-ERROR-STATUS
               PERFORM REFUSE
           END-IF
           GOBACK.

       READ-CHUNK-SIZE.
           MOVE 0 TO WS-SIZE WS-DIGITS
           PERFORM VARYING WS-I FROM WS-POS BY 1
                   UNTIL WS-I >= WS-POS + WS-LL
               MOVE LK-BUF(WS-I:1) TO WS-CH
               IF WS-CH = ';' OR WS-CH = ' ' OR WS-CH = X'09'
                   EXIT PERFORM
               END-IF
               IF WS-CH IS NOT HEX-CHAR
                   PERFORM REFUSE
               END-IF
               INSPECT WS-CH CONVERTING 'abcdef' TO 'ABCDEF'
               MOVE 0 TO WS-DIGIT
               INSPECT WS-HEX TALLYING WS-DIGIT
                   FOR CHARACTERS BEFORE INITIAL WS-CH
               COMPUTE WS-SIZE = WS-SIZE * 16 + WS-DIGIT
               ADD 1 TO WS-DIGITS
               IF WS-SIZE > MAX-BODY
                   MOVE 413 TO HX-ERROR-STATUS
                   PERFORM REFUSE
               END-IF
           END-PERFORM
           IF WS-DIGITS = 0
               PERFORM REFUSE
           END-IF
      *>   Extensions are ignored, but a control character in one,
      *>   a bare CR or LF above all, is refused: another parser may
      *>   end the line there and read a different body.
           IF WS-I < WS-POS + WS-LL
               IF LK-BUF(WS-I:WS-POS + WS-LL - WS-I)
                       IS NOT FIELD-CHAR
                   PERFORM REFUSE
               END-IF
           END-IF.

      *> Trailer fields are discarded, but each must be a well-formed
      *> field line, for the same reason as the chunk extensions.
       SKIP-TRAILERS.
           PERFORM FOREVER
               PERFORM FIND-LINE
               IF WS-LL = 0
                   COMPUTE HX-CONSUMED = WS-POS + 1
                   EXIT PERFORM
               END-IF
               PERFORM CHECK-TRAILER
               COMPUTE WS-POS = WS-POS + WS-LL + 2
           END-PERFORM.

       CHECK-TRAILER.
           IF LK-BUF(WS-POS:WS-LL) IS NOT FIELD-CHAR
               PERFORM REFUSE
           END-IF
           MOVE 0 TO WS-COLON
           INSPECT LK-BUF(WS-POS:WS-LL) TALLYING WS-COLON
               FOR CHARACTERS BEFORE INITIAL ':'
           IF WS-COLON = 0 OR WS-COLON >= WS-LL
               PERFORM REFUSE
           END-IF
           IF LK-BUF(WS-POS:WS-COLON) IS NOT TCHAR
               PERFORM REFUSE
           END-IF.
