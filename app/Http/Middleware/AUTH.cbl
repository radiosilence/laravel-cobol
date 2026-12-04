      *> app/Http/Middleware/AUTH.cbl
      *> RACF-compatible authentication, as z/OSMF does it: HTTP
      *> Basic with a RACF user ID and password phrase. The user
      *> must be RACF_ALLOWED_USER, in any case, and the password
      *> RACF_PASSWORD, exactly. With no RACF_PASSWORD set nobody
      *> gets in, as with a PROTECTED user ID. On the way through,
      *> REQ-RACF-USER becomes the user: Auth::user(), uppercase.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. AUTH.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           CLASS RACF-CHAR IS 'A' THRU 'Z' '0' THRU '9' '#' '$' '@'.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ALLOWED                 PIC X(8).
       01  WS-SECRET                  PIC X(256).
       01  WS-USER                    PIC X(100).
       01  WS-USER-LEN                PIC S9(9) COMP-5.
       01  WS-PASSWORD                PIC X(256).
       01  WS-DIFF                    PIC S9(9) COMP-5.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-SHOWN                   PIC X(8).
       01  WS-JSON                    PIC X(300).
       01  WS-CHALLENGE               PIC X(60) VALUE
               'WWW-Authenticate: Basic realm="RACF", charset="UTF-8"'.

       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.
       COPY MW-CONTROL.

       PROCEDURE DIVISION USING REQUEST RESPONSE MW-CONTROL.
       MAIN-LINE.
           IF MW-AFTER
               GOBACK
           END-IF
           MOVE SPACES TO REQ-RACF-USER
           CALL 'ENV' USING BY CONTENT 'RACF_ALLOWED_USER'
                            BY REFERENCE WS-ALLOWED
           MOVE FUNCTION UPPER-CASE(WS-ALLOWED) TO WS-ALLOWED
           CALL 'ENV' USING BY CONTENT 'RACF_PASSWORD'
                            BY REFERENCE WS-SECRET
           CALL 'REQUEST-CREDENTIALS' USING REQUEST
                                      BY REFERENCE WS-USER
                                                   WS-PASSWORD
           MOVE FUNCTION UPPER-CASE(WS-USER) TO WS-USER
           MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-USER TRAILING))
               TO WS-USER-LEN

      *>   Every character of the password is compared, so the time
      *>   taken says nothing about how close a guess was.
           MOVE 0 TO WS-DIFF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 256
               IF WS-PASSWORD(WS-I:1) NOT = WS-SECRET(WS-I:1)
                   ADD 1 TO WS-DIFF
               END-IF
           END-PERFORM
           IF WS-SECRET = SPACES OR WS-ALLOWED = SPACES
              OR WS-USER = SPACES OR WS-USER-LEN > 8
              OR WS-USER(1:8) NOT = WS-ALLOWED
               ADD 1 TO WS-DIFF
           END-IF

           IF WS-DIFF = 0
               MOVE WS-ALLOWED TO REQ-RACF-USER
           ELSE
               PERFORM REFUSE
           END-IF
           GOBACK.

      *> The message names the user only if it is a user ID RACF
      *> could have, which also keeps it safe to put in JSON.
       REFUSE.
           MOVE '*UNKNOWN' TO WS-SHOWN
           IF WS-USER-LEN > 0 AND WS-USER-LEN <= 8
              AND WS-USER(1:WS-USER-LEN) IS RACF-CHAR
               MOVE WS-USER(1:8) TO WS-SHOWN
           END-IF
           MOVE SPACES TO WS-JSON
           STRING '{"message":"ICH408I USER('
                  FUNCTION TRIM(WS-SHOWN)
                  ') GROUP(WEB) NAME(UNKNOWN) '
                  'LOGON/JOB INITIATION - ACCESS REVOKED"}'
                  DELIMITED BY SIZE INTO WS-JSON
           END-STRING
           CALL 'RESPONSE-JSON' USING RESPONSE WS-JSON
           MOVE 401 TO RES-STATUS
           CALL 'RESPONSE-HEADER' USING RESPONSE WS-CHALLENGE
           SET MW-HALT TO TRUE.
