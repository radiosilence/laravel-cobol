      *> cobtisan route:list
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ROUTE-LIST.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ROUTES.
       COPY MIDDLEWARE.
       01  WS-R                       PIC 9(3).
       01  WS-M                       PIC 9(2).
       01  WS-LINE                    PIC X(120).
       01  WS-URI-LEN                 PIC 9(3).
       01  WS-D                       PIC 9(3).
       01  WS-TARGET                  PIC X(62).
       01  WS-COUNT                   PIC ZZ9.

       PROCEDURE DIVISION.
       MAIN-LINE.
           CALL 'BOOTSTRAP'

           DISPLAY ' '
           PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > RT-COUNT
               MOVE SPACES TO WS-LINE WS-TARGET
               MOVE RT-METHOD(WS-R) TO WS-LINE(3:8)
               MOVE RT-URI(WS-R) TO WS-LINE(11:40)
               MOVE FUNCTION LENGTH(
                        FUNCTION TRIM(RT-URI(WS-R) TRAILING))
                   TO WS-URI-LEN
               PERFORM VARYING WS-D FROM 12 BY 1 UNTIL WS-D > 52
                   IF WS-D > 11 + WS-URI-LEN
                       MOVE '.' TO WS-LINE(WS-D:1)
                   END-IF
               END-PERFORM
               STRING FUNCTION TRIM(RT-CONTROLLER(WS-R))
                      '@' FUNCTION TRIM(RT-ACTION(WS-R))
                      DELIMITED BY SIZE INTO WS-TARGET
               END-STRING
               MOVE WS-TARGET TO WS-LINE(54:)
               DISPLAY FUNCTION TRIM(WS-LINE TRAILING)
               PERFORM VARYING WS-M FROM 1 BY 1
                       UNTIL WS-M > RT-MW-COUNT(WS-R)
                   DISPLAY '           '
                           '  > '
                           FUNCTION TRIM(RT-MIDDLEWARE(WS-R, WS-M))
               END-PERFORM
           END-PERFORM
           MOVE RT-COUNT TO WS-COUNT
           DISPLAY ' '
           DISPLAY '                    Showing ['
                   FUNCTION TRIM(WS-COUNT) '] routes'
           DISPLAY ' '
           GOBACK.
