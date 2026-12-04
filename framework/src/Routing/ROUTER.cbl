      *> Illuminate\Routing\Router - matches the request, runs the
      *> middleware onion, and dispatches to the controller.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ROUTER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ROUTES.
       COPY MIDDLEWARE.
       COPY MW-CONTROL.
       01  WS-R                       PIC S9(9) COMP-5.
       01  WS-FOUND                   PIC S9(9) COMP-5.
       01  WS-S                       PIC S9(9) COMP-5.
       01  WS-OK                      PIC X.
       01  WS-PATH-SEGS.
           05  WS-PATH-SEG OCCURS 8 TIMES PIC X(100).
       01  WS-PAT-SEGS.
           05  WS-PAT-SEG  OCCURS 8 TIMES PIC X(100).
       01  WS-PARAM-NAME              PIC X(100).
       01  WS-PIPE-COUNT              PIC S9(9) COMP-5.
       01  WS-PIPELINE.
           05  WS-PIPE OCCURS 15 TIMES PIC X(30).
       01  WS-P                       PIC S9(9) COMP-5.
       01  WS-RAN                     PIC S9(9) COMP-5.
       01  WS-TARGET                  PIC X(30).
       01  WS-HALTED                  PIC X.
       01  WS-MSG                     PIC X(200).

       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.

       PROCEDURE DIVISION USING REQUEST RESPONSE.
       MAIN-LINE.
           PERFORM FIND-ROUTE
           IF WS-FOUND = 0
               MOVE SPACES TO WS-MSG
               STRING 'The route ' FUNCTION TRIM(REQ-PATH)
                      ' could not be found.' DELIMITED BY SIZE
                      INTO WS-MSG
               END-STRING
               CALL 'ABEND' USING BY CONTENT '404'
                                  BY REFERENCE WS-MSG RESPONSE
               GOBACK
           END-IF

           PERFORM BIND-PARAMETERS
           PERFORM BUILD-PIPELINE

      *>   The onion, outside in.
           MOVE 'N' TO WS-HALTED
           MOVE 0 TO WS-RAN
           PERFORM VARYING WS-P FROM 1 BY 1
                   UNTIL WS-P > WS-PIPE-COUNT OR WS-HALTED = 'Y'
               SET MW-BEFORE TO TRUE
               SET MW-PASS TO TRUE
               MOVE WS-PIPE(WS-P) TO WS-TARGET
               PERFORM CALL-MIDDLEWARE
               IF MW-HALT
                   MOVE 'Y' TO WS-HALTED
               ELSE
                   MOVE WS-P TO WS-RAN
               END-IF
           END-PERFORM

           IF WS-HALTED = 'N'
               PERFORM CALL-CONTROLLER
           END-IF

      *>   ...and back out again.
           PERFORM VARYING WS-P FROM WS-RAN BY -1 UNTIL WS-P < 1
               SET MW-AFTER TO TRUE
               SET MW-PASS TO TRUE
               MOVE WS-PIPE(WS-P) TO WS-TARGET
               PERFORM CALL-MIDDLEWARE
           END-PERFORM
           GOBACK.

       FIND-ROUTE.
           MOVE 0 TO WS-FOUND
           INITIALIZE WS-PATH-SEGS
           UNSTRING REQ-PATH DELIMITED BY '/'
               INTO WS-PATH-SEG(1) WS-PATH-SEG(2) WS-PATH-SEG(3)
                    WS-PATH-SEG(4) WS-PATH-SEG(5) WS-PATH-SEG(6)
                    WS-PATH-SEG(7) WS-PATH-SEG(8)
           END-UNSTRING
           PERFORM VARYING WS-R FROM 1 BY 1
                   UNTIL WS-R > RT-COUNT OR WS-FOUND > 0
               IF RT-METHOD(WS-R) = REQ-METHOD
                   PERFORM MATCH-ROUTE
                   IF WS-OK = 'Y'
                       MOVE WS-R TO WS-FOUND
                   END-IF
               END-IF
           END-PERFORM.

       MATCH-ROUTE.
           INITIALIZE WS-PAT-SEGS
           UNSTRING RT-URI(WS-R) DELIMITED BY '/'
               INTO WS-PAT-SEG(1) WS-PAT-SEG(2) WS-PAT-SEG(3)
                    WS-PAT-SEG(4) WS-PAT-SEG(5) WS-PAT-SEG(6)
                    WS-PAT-SEG(7) WS-PAT-SEG(8)
           END-UNSTRING
           MOVE 'Y' TO WS-OK
           PERFORM VARYING WS-S FROM 1 BY 1
                   UNTIL WS-S > 8 OR WS-OK = 'N'
               IF WS-PAT-SEG(WS-S)(1:1) = '{'
                   IF WS-PATH-SEG(WS-S) = SPACES
                       MOVE 'N' TO WS-OK
                   END-IF
               ELSE
                   IF WS-PAT-SEG(WS-S) NOT = WS-PATH-SEG(WS-S)
                       MOVE 'N' TO WS-OK
                   END-IF
               END-IF
           END-PERFORM.

      *> Route model binding's humble ancestor: {id} -> 'id'.
       BIND-PARAMETERS.
           MOVE WS-FOUND TO WS-R
           PERFORM MATCH-ROUTE
           MOVE 0 TO REQ-PARAM-COUNT
           MOVE RT-ACTION(WS-FOUND) TO REQ-ACTION
           PERFORM VARYING WS-S FROM 1 BY 1 UNTIL WS-S > 8
               IF WS-PAT-SEG(WS-S)(1:1) = '{'
                  AND REQ-PARAM-COUNT < 5
                   ADD 1 TO REQ-PARAM-COUNT
                   MOVE SPACES TO WS-PARAM-NAME
                   UNSTRING WS-PAT-SEG(WS-S)(2:99) DELIMITED BY '}'
                       INTO WS-PARAM-NAME
                   END-UNSTRING
                   MOVE WS-PARAM-NAME
                       TO REQ-PARAM-NAME(REQ-PARAM-COUNT)
                   MOVE WS-PATH-SEG(WS-S)
                       TO REQ-PARAM-VALUE(REQ-PARAM-COUNT)
               END-IF
           END-PERFORM.

       BUILD-PIPELINE.
           MOVE 0 TO WS-PIPE-COUNT
           PERFORM VARYING WS-P FROM 1 BY 1
                   UNTIL WS-P > MW-GLOBAL-COUNT
               ADD 1 TO WS-PIPE-COUNT
               MOVE MW-GLOBAL(WS-P) TO WS-PIPE(WS-PIPE-COUNT)
           END-PERFORM
           PERFORM VARYING WS-P FROM 1 BY 1
                   UNTIL WS-P > RT-MW-COUNT(WS-FOUND)
               ADD 1 TO WS-PIPE-COUNT
               MOVE RT-MIDDLEWARE(WS-FOUND, WS-P)
                   TO WS-PIPE(WS-PIPE-COUNT)
           END-PERFORM.

       CALL-MIDDLEWARE.
           CALL WS-TARGET USING REQUEST RESPONSE MW-CONTROL
               ON EXCEPTION
                   PERFORM MODULE-NOT-FOUND
                   SET MW-HALT TO TRUE
           END-CALL.

       CALL-CONTROLLER.
           MOVE RT-CONTROLLER(WS-FOUND) TO WS-TARGET
           CALL WS-TARGET USING REQUEST RESPONSE
               ON EXCEPTION
                   PERFORM MODULE-NOT-FOUND
           END-CALL.

       MODULE-NOT-FOUND.
           MOVE SPACES TO WS-MSG
           STRING 'Target class [' FUNCTION TRIM(WS-TARGET)
                  '] does not exist. Did you run cobtisan build?'
                  DELIMITED BY SIZE INTO WS-MSG
           END-STRING
           CALL 'ABEND' USING BY CONTENT 'S806'
                              BY REFERENCE WS-MSG RESPONSE.
