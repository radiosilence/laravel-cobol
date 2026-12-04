      *> app/Http/Controllers/WELCOME-CONTROLLER.cbl
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WELCOME-CONTROLLER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY VIEW-DATA.
       01  WS-APP-NAME                PIC X(100).
       01  WS-NOW                     PIC X(21).
       01  WS-TIME                    PIC X(20).

       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.

       PROCEDURE DIVISION USING REQUEST RESPONSE.
      *> PHP has method dispatch. We have EVALUATE.
       DISPATCH.
           EVALUATE REQ-ACTION
               WHEN 'INDEX' PERFORM INDEX-ACTION
               WHEN OTHER
                   CALL 'ABEND' USING BY CONTENT 'S0C1'
                       BY CONTENT 'Method does not exist.'
                       BY REFERENCE RESPONSE
           END-EVALUATE
           GOBACK.

       INDEX-ACTION.
           MOVE 0 TO VD-COUNT
           CALL 'ENV' USING BY CONTENT 'APP_NAME'
                            BY REFERENCE WS-APP-NAME
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO WS-TIME
           STRING WS-NOW(1:4) '-' WS-NOW(5:2) '-' WS-NOW(7:2) ' '
                  WS-NOW(9:2) ':' WS-NOW(11:2)
                  DELIMITED BY SIZE INTO WS-TIME
           END-STRING
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'APP-NAME'
                                 WS-APP-NAME
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'TIME' WS-TIME
           CALL 'VIEW-RENDER' USING BY CONTENT 'welcome'
                                    BY REFERENCE VIEW-DATA RESPONSE.
