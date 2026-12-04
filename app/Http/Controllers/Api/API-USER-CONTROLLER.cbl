      *> app/Http/Controllers/Api/API-USER-CONTROLLER.cbl
      *> JSON, hand-assembled with STRING. Artisanal.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. API-USER-CONTROLLER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY USER-RECORD.
       COPY USER-COLLECTION.
       01  MODEL-STATUS               PIC XX.
       01  WS-ID-IN                   PIC X(100).
       01  WS-ID-ED                   PIC Z(8)9.
       01  WS-JSON                    PIC X(30000).
       01  WS-PTR                     PIC S9(9) COMP-5.
       01  WS-I                       PIC S9(9) COMP-5.

       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.

       PROCEDURE DIVISION USING REQUEST RESPONSE.
       DISPATCH.
           EVALUATE REQ-ACTION
               WHEN 'INDEX' PERFORM INDEX-ACTION
               WHEN 'SHOW'  PERFORM SHOW-ACTION
           END-EVALUATE
           GOBACK.

      *> GET /api/users
       INDEX-ACTION.
           CALL 'USER-MODEL' USING BY CONTENT 'ALL'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD USER-COLLECTION
           MOVE 1 TO WS-PTR
           STRING '{"data":[' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
           END-STRING
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > UC-COUNT
               IF WS-I > 1
                   STRING ',' DELIMITED BY SIZE
                       INTO WS-JSON WITH POINTER WS-PTR
                   END-STRING
               END-IF
               MOVE UC-ITEM(WS-I) TO USER-RECORD
               PERFORM APPEND-USER-JSON
           END-PERFORM
           STRING ']}' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
           END-STRING
           CALL 'RESPONSE-JSON' USING RESPONSE
                                      WS-JSON(1:WS-PTR - 1).

      *> GET /api/users/{id}
       SHOW-ACTION.
           CALL 'REQUEST-INPUT' USING REQUEST BY CONTENT 'id'
                                      BY REFERENCE WS-ID-IN
           IF FUNCTION TEST-NUMVAL(WS-ID-IN) NOT = 0
               CALL 'RESPONSE-JSON' USING RESPONSE
                   BY CONTENT '{"message":"S0C7 DATA EXCEPTION"}'
               MOVE 500 TO RES-STATUS
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION NUMVAL(WS-ID-IN) TO USER-ID
           CALL 'USER-MODEL' USING BY CONTENT 'FIND'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD
           IF MODEL-STATUS NOT = '00'
               CALL 'RESPONSE-JSON' USING RESPONSE
                   BY CONTENT '{"message":"Not Found"}'
               MOVE 404 TO RES-STATUS
               EXIT PARAGRAPH
           END-IF
           MOVE 1 TO WS-PTR
           STRING '{"data":' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
           END-STRING
           PERFORM APPEND-USER-JSON
           STRING '}' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
           END-STRING
           CALL 'RESPONSE-JSON' USING RESPONSE
                                      WS-JSON(1:WS-PTR - 1).

       APPEND-USER-JSON.
           MOVE USER-ID TO WS-ID-ED
           STRING '{"id":'      FUNCTION TRIM(WS-ID-ED)
                  ',"name":"'   FUNCTION TRIM(USER-NAME)
                  '","email":"' FUNCTION TRIM(USER-EMAIL)
                  '","created_at":"'
                  FUNCTION TRIM(USER-CREATED-AT)
                  '"}'
                  DELIMITED BY SIZE
                  INTO WS-JSON WITH POINTER WS-PTR
           END-STRING.
