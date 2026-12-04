      *> app/Http/Controllers/Api/API-USER-CONTROLLER.cbl
      *> JSON, hand-assembled with STRING. Artisanal. The strings
      *> go through JSON-STRING, so a quote in a name stays a quote.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. API-USER-CONTROLLER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY USER-RECORD.
       COPY USER-COLLECTION.
       01  MODEL-STATUS               PIC XX.
       01  WS-ID-IN                   PIC X(100).
       01  WS-ID-LEN                  PIC S9(9) COMP-5.
       01  WS-ID-ED                   PIC Z(8)9.
       01  WS-JSON                    PIC X(64000).
      *>   0 once anything has overflowed WS-JSON.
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
               WHEN OTHER
                   CALL 'RESPONSE-JSON' USING RESPONSE BY CONTENT
                       '{"message":"S0C1 OPERATION EXCEPTION"}'
                   MOVE 500 TO RES-STATUS
           END-EVALUATE
           GOBACK.

      *> GET /api/users
       INDEX-ACTION.
           CALL 'USER-MODEL' USING BY CONTENT 'ALL'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD USER-COLLECTION
           IF MODEL-STATUS NOT = '00'
               PERFORM DATASET-FAILED
               EXIT PARAGRAPH
           END-IF
           MOVE 1 TO WS-PTR
           STRING '{"data":[' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
               ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > UC-COUNT
               IF WS-I > 1
                   STRING ',' DELIMITED BY SIZE
                       INTO WS-JSON WITH POINTER WS-PTR
                       ON OVERFLOW MOVE 0 TO WS-PTR
                   END-STRING
               END-IF
               MOVE UC-ITEM(WS-I) TO USER-RECORD
               PERFORM APPEND-USER-JSON
           END-PERFORM
           STRING ']}' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
               ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING
           PERFORM SEND-JSON.

      *> GET /api/users/{id}
       SHOW-ACTION.
           CALL 'REQUEST-INPUT' USING REQUEST BY CONTENT 'id'
                                      BY REFERENCE WS-ID-IN
           MOVE 0 TO WS-ID-LEN
           IF WS-ID-IN NOT = SPACES
               MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-ID-IN TRAILING))
                   TO WS-ID-LEN
           END-IF
           IF WS-ID-LEN = 0 OR WS-ID-LEN > 9
              OR WS-ID-IN(1:WS-ID-LEN) IS NOT NUMERIC
               CALL 'RESPONSE-JSON' USING RESPONSE
                   BY CONTENT '{"message":"S0C7 DATA EXCEPTION"}'
               MOVE 500 TO RES-STATUS
               EXIT PARAGRAPH
           END-IF
           MOVE WS-ID-IN(1:WS-ID-LEN) TO USER-ID
           CALL 'USER-MODEL' USING BY CONTENT 'FIND'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD
           IF MODEL-STATUS = '23'
               CALL 'RESPONSE-JSON' USING RESPONSE
                   BY CONTENT '{"message":"Not Found"}'
               MOVE 404 TO RES-STATUS
               EXIT PARAGRAPH
           END-IF
           IF MODEL-STATUS NOT = '00'
               PERFORM DATASET-FAILED
               EXIT PARAGRAPH
           END-IF
           MOVE 1 TO WS-PTR
           STRING '{"data":' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
               ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING
           PERFORM APPEND-USER-JSON
           STRING '}' DELIMITED BY SIZE
               INTO WS-JSON WITH POINTER WS-PTR
               ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING
           PERFORM SEND-JSON.

       APPEND-USER-JSON.
           MOVE USER-ID TO WS-ID-ED
           STRING '{"id":' FUNCTION TRIM(WS-ID-ED) ',"name":'
                  DELIMITED BY SIZE
                  INTO WS-JSON WITH POINTER WS-PTR
                  ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING
           CALL 'JSON-STRING' USING USER-NAME WS-JSON WS-PTR
           STRING ',"email":' DELIMITED BY SIZE
                  INTO WS-JSON WITH POINTER WS-PTR
                  ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING
           CALL 'JSON-STRING' USING USER-EMAIL WS-JSON WS-PTR
           STRING ',"created_at":' DELIMITED BY SIZE
                  INTO WS-JSON WITH POINTER WS-PTR
                  ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING
           CALL 'JSON-STRING' USING USER-CREATED-AT WS-JSON WS-PTR
           STRING '}' DELIMITED BY SIZE
                  INTO WS-JSON WITH POINTER WS-PTR
                  ON OVERFLOW MOVE 0 TO WS-PTR
           END-STRING.

      *> Half a JSON document is worse than none.
       SEND-JSON.
           IF WS-PTR < 2
               CALL 'RESPONSE-JSON' USING RESPONSE
                   BY CONTENT '{"message":"S0C4 RESPONSE TOO LARGE"}'
               MOVE 500 TO RES-STATUS
           ELSE
               CALL 'RESPONSE-JSON' USING RESPONSE
                                          WS-JSON(1:WS-PTR - 1)
           END-IF.

       DATASET-FAILED.
           CALL 'RESPONSE-JSON' USING RESPONSE
               BY CONTENT '{"message":"S013 USERS DATASET UNAVAILABLE"}'
           MOVE 500 TO RES-STATUS.
