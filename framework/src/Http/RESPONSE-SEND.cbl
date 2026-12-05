      *> $response->send() - serializes RESPONSE as an HTTP/1.1
      *> message into a buffer for the worker to write.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RESPONSE-SEND.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-PTR                     PIC S9(9) COMP-5.
       01  WS-BODY-LEN                PIC S9(9) COMP-5.
       01  WS-REASON                  PIC X(40).
       01  WS-LEN-ED                  PIC Z(8)9.
       01  WS-HEADER                  PIC X(200).
       01  WS-CRLF                    PIC XX VALUE X'0D0A'.
       01  WS-HAS-BODY                PIC X.

       LINKAGE SECTION.
       COPY RESPONSE.
       COPY HTTP-EXCHANGE.
       01  LK-OUT                     PIC X(70000).
       01  LK-OUT-LEN                 PIC S9(9) COMP-5.

       PROCEDURE DIVISION USING RESPONSE HTTP-EXCHANGE
                                LK-OUT LK-OUT-LEN.
       MAIN-LINE.
           IF RES-STATUS < 100
               MOVE 500 TO RES-STATUS
           END-IF
           PERFORM LOOK-UP-REASON
           MOVE 1 TO WS-PTR
           STRING 'HTTP/1.1 ' RES-STATUS ' '
                  FUNCTION TRIM(WS-REASON) WS-CRLF
                  'Date: ' HX-DATE WS-CRLF
                  DELIMITED BY SIZE INTO LK-OUT WITH POINTER WS-PTR
           END-STRING

      *>   204 and 304 carry no body and so no length.
           MOVE 'Y' TO WS-HAS-BODY
           IF RES-STATUS = 204 OR RES-STATUS = 304
               MOVE 'N' TO WS-HAS-BODY
           END-IF
           MOVE RES-BODY-LEN TO WS-BODY-LEN
           IF WS-BODY-LEN < 0 OR WS-HAS-BODY = 'N'
               MOVE 0 TO WS-BODY-LEN
           END-IF
           IF WS-BODY-LEN > LENGTH OF RES-BODY
               MOVE LENGTH OF RES-BODY TO WS-BODY-LEN
           END-IF

           IF RES-CONTENT-TYPE NOT = SPACES AND WS-HAS-BODY = 'Y'
               MOVE RES-CONTENT-TYPE TO WS-HEADER
               INSPECT WS-HEADER CONVERTING X'0D0A' TO '  '
               STRING 'Content-Type: '
                      FUNCTION TRIM(WS-HEADER) WS-CRLF
                      DELIMITED BY SIZE
                      INTO LK-OUT WITH POINTER WS-PTR
               END-STRING
           END-IF
           IF WS-HAS-BODY = 'Y'
               MOVE WS-BODY-LEN TO WS-LEN-ED
               STRING 'Content-Length: '
                      FUNCTION TRIM(WS-LEN-ED) WS-CRLF
                      DELIMITED BY SIZE
                      INTO LK-OUT WITH POINTER WS-PTR
               END-STRING
           END-IF
           EVALUATE TRUE
               WHEN HX-KEEP-ALIVE NOT = 'Y'
                   STRING 'Connection: close' WS-CRLF
                          DELIMITED BY SIZE
                          INTO LK-OUT WITH POINTER WS-PTR
                   END-STRING
               WHEN HX-MINOR-VERSION = 0
                   STRING 'Connection: keep-alive' WS-CRLF
                          DELIMITED BY SIZE
                          INTO LK-OUT WITH POINTER WS-PTR
                   END-STRING
           END-EVALUATE

      *>   A CR or LF in a header value would let it start a header
      *>   or a body of its own, so they become spaces.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > RES-HEADER-COUNT
               MOVE RES-HEADER(WS-I) TO WS-HEADER
               INSPECT WS-HEADER CONVERTING X'0D0A' TO '  '
               IF WS-HEADER NOT = SPACES
                   STRING FUNCTION TRIM(WS-HEADER TRAILING) WS-CRLF
                          DELIMITED BY SIZE
                          INTO LK-OUT WITH POINTER WS-PTR
                   END-STRING
               END-IF
           END-PERFORM
           STRING WS-CRLF DELIMITED BY SIZE
                  INTO LK-OUT WITH POINTER WS-PTR
           END-STRING
           COMPUTE LK-OUT-LEN = WS-PTR - 1

      *>   HEAD gets the length of the body it does not get.
           IF WS-BODY-LEN > 0 AND HX-HEAD NOT = 'Y'
               MOVE RES-BODY(1:WS-BODY-LEN)
                   TO LK-OUT(WS-PTR:WS-BODY-LEN)
               ADD WS-BODY-LEN TO LK-OUT-LEN
           END-IF
           GOBACK.

       LOOK-UP-REASON.
           EVALUATE RES-STATUS
               WHEN 100 MOVE 'Continue'               TO WS-REASON
               WHEN 200 MOVE 'OK'                     TO WS-REASON
               WHEN 201 MOVE 'Created'                TO WS-REASON
               WHEN 202 MOVE 'Accepted'               TO WS-REASON
               WHEN 204 MOVE 'No Content'             TO WS-REASON
               WHEN 301 MOVE 'Moved Permanently'      TO WS-REASON
               WHEN 302 MOVE 'Found'                  TO WS-REASON
               WHEN 303 MOVE 'See Other'              TO WS-REASON
               WHEN 304 MOVE 'Not Modified'           TO WS-REASON
               WHEN 307 MOVE 'Temporary Redirect'     TO WS-REASON
               WHEN 308 MOVE 'Permanent Redirect'     TO WS-REASON
               WHEN 400 MOVE 'Bad Request'            TO WS-REASON
               WHEN 401 MOVE 'Unauthorized'           TO WS-REASON
               WHEN 403 MOVE 'Forbidden'              TO WS-REASON
               WHEN 404 MOVE 'Not Found'              TO WS-REASON
               WHEN 405 MOVE 'Method Not Allowed'     TO WS-REASON
               WHEN 408 MOVE 'Request Timeout'        TO WS-REASON
               WHEN 413 MOVE 'Content Too Large'      TO WS-REASON
               WHEN 414 MOVE 'URI Too Long'           TO WS-REASON
               WHEN 417 MOVE 'Expectation Failed'     TO WS-REASON
               WHEN 419 MOVE 'Page Expired'           TO WS-REASON
               WHEN 422 MOVE 'Unprocessable Content'  TO WS-REASON
               WHEN 429 MOVE 'Too Many Requests'      TO WS-REASON
               WHEN 431 MOVE 'Request Header Fields Too Large'
                                                      TO WS-REASON
               WHEN 500 MOVE 'Internal Server Error'  TO WS-REASON
               WHEN 501 MOVE 'Not Implemented'        TO WS-REASON
               WHEN 503 MOVE 'Service Unavailable'    TO WS-REASON
               WHEN 505 MOVE 'HTTP Version Not Supported'
                                                      TO WS-REASON
               WHEN OTHER MOVE 'Unknown'              TO WS-REASON
           END-EVALUATE.
