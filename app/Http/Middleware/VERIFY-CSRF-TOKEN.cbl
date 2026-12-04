      *> app/Http/Middleware/VERIFY-CSRF-TOKEN.cbl
      *> Anything but GET, HEAD and OPTIONS must carry a _token
      *> field, or an X-CSRF-TOKEN header, equal to its XSRF-TOKEN
      *> cookie. The cookie is HttpOnly and SameSite=Lax, so another
      *> site can neither read it nor send it along. With
      *> SESSION_SECURE_COOKIE=true it is __Host-XSRF-TOKEN, which a
      *> sibling subdomain cannot plant either. The API is exempt:
      *> it has RACF.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. VERIFY-CSRF-TOKEN.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           CLASS TOKEN-CHAR IS '0' THRU '9' 'a' THRU 'f'.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY CSRF-STATE.
       01  WS-SECURE                  PIC X(10).
       01  WS-COOKIE-NAME             PIC X(20).
       01  WS-COOKIES                 PIC X(512).
       01  WS-PAIR                    PIC X(512).
       01  WS-NAME                    PIC X(100).
       01  WS-VALUE                   PIC X(512).
       01  WS-PTR                     PIC S9(9) COMP-5.
       01  WS-FOUND                   PIC S9(9) COMP-5.
       01  WS-SUBMITTED               PIC X(200).
       01  WS-DIFF                    PIC S9(9) COMP-5.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-HEADER                  PIC X(200).

       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.
       COPY MW-CONTROL.

       PROCEDURE DIVISION USING REQUEST RESPONSE MW-CONTROL.
       MAIN-LINE.
           IF REQ-PATH(1:5) = '/api/'
               GOBACK
           END-IF
           CALL 'ENV' USING BY CONTENT 'SESSION_SECURE_COOKIE'
                            BY REFERENCE WS-SECURE
           MOVE FUNCTION LOWER-CASE(WS-SECURE) TO WS-SECURE
           IF WS-SECURE = 'true'
               MOVE '__Host-XSRF-TOKEN' TO WS-COOKIE-NAME
           ELSE
               MOVE 'XSRF-TOKEN' TO WS-COOKIE-NAME
           END-IF
           IF MW-AFTER
               IF CS-ISSUED = 'Y'
                   PERFORM SEND-COOKIE
               END-IF
               GOBACK
           END-IF
           PERFORM READ-COOKIE
           IF REQ-METHOD = 'GET' OR 'HEAD' OR 'OPTIONS'
               GOBACK
           END-IF
           PERFORM COMPARE-TOKENS
           IF WS-DIFF NOT = 0
               CALL 'ABEND' USING BY CONTENT '419'
                                  BY CONTENT 'CSRF token mismatch.'
                                  BY REFERENCE RESPONSE
               SET MW-HALT TO TRUE
           END-IF
           GOBACK.

      *> Exactly one well-formed cookie of ours, or none at all: a
      *> second one means somebody planted it.
       READ-COOKIE.
           CALL 'REQUEST-HEADER' USING REQUEST BY CONTENT 'COOKIE'
                                       BY REFERENCE WS-COOKIES
           MOVE 0 TO WS-FOUND
           MOVE 1 TO WS-PTR
           PERFORM UNTIL WS-PTR > LENGTH OF WS-COOKIES
               MOVE SPACES TO WS-PAIR WS-NAME WS-VALUE
               UNSTRING WS-COOKIES DELIMITED BY ';'
                   INTO WS-PAIR WITH POINTER WS-PTR
               END-UNSTRING
               MOVE FUNCTION TRIM(WS-PAIR LEADING) TO WS-PAIR
               UNSTRING WS-PAIR DELIMITED BY '='
                   INTO WS-NAME WS-VALUE
               END-UNSTRING
               IF WS-NAME = WS-COOKIE-NAME
                   ADD 1 TO WS-FOUND
                   IF WS-VALUE(1:64) IS TOKEN-CHAR
                      AND WS-VALUE(65:) = SPACES
                       MOVE WS-VALUE(1:64) TO CS-TOKEN
                   END-IF
               END-IF
           END-PERFORM
           IF WS-FOUND NOT = 1
               MOVE SPACES TO CS-TOKEN
           END-IF.

      *> Every character is compared, so the time taken says
      *> nothing about how much of a guess was right.
       COMPARE-TOKENS.
           CALL 'REQUEST-INPUT' USING REQUEST
                                      BY CONTENT '_token'
                                      BY REFERENCE WS-SUBMITTED
           IF WS-SUBMITTED = SPACES
               CALL 'REQUEST-HEADER' USING REQUEST
                                           BY CONTENT 'X-CSRF-TOKEN'
                                           BY REFERENCE WS-SUBMITTED
           END-IF
           MOVE 1 TO WS-DIFF
           IF CS-TOKEN = SPACES OR WS-SUBMITTED(65:) NOT = SPACES
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-DIFF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 64
               IF WS-SUBMITTED(WS-I:1) NOT = CS-TOKEN(WS-I:1)
                   ADD 1 TO WS-DIFF
               END-IF
           END-PERFORM.

       SEND-COOKIE.
           MOVE SPACES TO WS-HEADER
           MOVE 1 TO WS-PTR
           STRING 'Set-Cookie: ' DELIMITED BY SIZE
                  WS-COOKIE-NAME DELIMITED BY SPACE
                  '=' CS-TOKEN '; Path=/; HttpOnly; SameSite=Lax'
                  DELIMITED BY SIZE
                  INTO WS-HEADER WITH POINTER WS-PTR
           END-STRING
           IF WS-SECURE = 'true'
               STRING '; Secure' DELIMITED BY SIZE
                   INTO WS-HEADER WITH POINTER WS-PTR
               END-STRING
           END-IF
           CALL 'RESPONSE-HEADER' USING RESPONSE WS-HEADER.
