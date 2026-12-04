      *> app/Http/Controllers/USER-CONTROLLER.cbl
      *>
      *> The PHP equivalent is about 15 lines long.
      *> We consider this a feature.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. USER-CONTROLLER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY USER-RECORD.
       COPY USER-COLLECTION.
       COPY VIEW-DATA.
       COPY VIEW-DATA REPLACING ==VIEW-DATA== BY ==ROW-DATA==.
       01  MODEL-STATUS               PIC XX.
       01  WS-ID-IN                   PIC X(100).
       01  WS-ID-LEN                  PIC 9(3).
       01  WS-ID-ED                   PIC Z(8)9.
       01  WS-ID-TXT                  PIC X(9).
       01  WS-COUNT-ED                PIC ZZ9.
       01  WS-COUNT-TXT               PIC X(3).
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-ROW                     PIC X(1000).
       01  WS-ROW-LEN                 PIC S9(9) COMP-5.
       01  WS-ROWS                    PIC X(16000).
       01  WS-ROWS-LEN                PIC S9(9) COMP-5.
       01  WS-NAME                    PIC X(200).
       01  WS-EMAIL                   PIC X(200).
       01  WS-MSG                     PIC X(200).
       01  WS-URL                     PIC X(100).
       01  WS-AT                      PIC 9(3).

       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.

       PROCEDURE DIVISION USING REQUEST RESPONSE.
      *> PHP has method dispatch. We have EVALUATE.
       DISPATCH.
           EVALUATE REQ-ACTION
               WHEN 'INDEX' PERFORM INDEX-ACTION
               WHEN 'SHOW'  PERFORM SHOW-ACTION
               WHEN 'STORE' PERFORM STORE-ACTION
               WHEN OTHER
                   CALL 'ABEND' USING BY CONTENT 'S0C1'
                       BY CONTENT 'Method does not exist.'
                       BY REFERENCE RESPONSE
           END-EVALUATE
           GOBACK.

      *> GET /users
       INDEX-ACTION.
           CALL 'USER-MODEL' USING BY CONTENT 'ALL'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD USER-COLLECTION
           IF MODEL-STATUS NOT = '00'
               PERFORM DATASET-FAILED
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-ROWS
           MOVE 0 TO WS-ROWS-LEN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > UC-COUNT
               MOVE UC-ITEM(WS-I) TO USER-RECORD
               MOVE 0 TO VD-COUNT OF ROW-DATA
               PERFORM SHARE-USER-ROW
               CALL 'VIEW-COMPILE' USING BY CONTENT 'users._row'
                   BY REFERENCE ROW-DATA WS-ROW WS-ROW-LEN
               IF WS-ROWS-LEN + WS-ROW-LEN <= 16000
                   MOVE WS-ROW(1:WS-ROW-LEN)
                       TO WS-ROWS(WS-ROWS-LEN + 1:WS-ROW-LEN)
                   ADD WS-ROW-LEN TO WS-ROWS-LEN
               END-IF
           END-PERFORM

           MOVE UC-COUNT TO WS-COUNT-ED
           MOVE FUNCTION TRIM(WS-COUNT-ED) TO WS-COUNT-TXT
           MOVE 0 TO VD-COUNT OF VIEW-DATA
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'COUNT'
                                 WS-COUNT-TXT
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'ROWS' WS-ROWS
           CALL 'VIEW-RENDER' USING BY CONTENT 'users.index'
                                    BY REFERENCE VIEW-DATA RESPONSE.

       SHARE-USER-ROW.
           MOVE USER-ID TO WS-ID-ED
           MOVE FUNCTION TRIM(WS-ID-ED) TO WS-ID-TXT
           CALL 'VIEW-SET' USING ROW-DATA BY CONTENT 'USER-ID'
                                 WS-ID-TXT
           CALL 'VIEW-SET' USING ROW-DATA BY CONTENT 'USER-NAME'
                                 USER-NAME
           CALL 'VIEW-SET' USING ROW-DATA BY CONTENT 'USER-EMAIL'
                                 USER-EMAIL
           CALL 'VIEW-SET' USING ROW-DATA
                                 BY CONTENT 'USER-CREATED-AT'
                                 USER-CREATED-AT.

      *> GET /users/{id}
       SHOW-ACTION.
           CALL 'REQUEST-INPUT' USING REQUEST BY CONTENT 'id'
                                      BY REFERENCE WS-ID-IN
           MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-ID-IN TRAILING))
               TO WS-ID-LEN
           IF WS-ID-IN = SPACES OR WS-ID-LEN > 9
              OR WS-ID-IN(1:WS-ID-LEN) IS NOT NUMERIC
               MOVE SPACES TO WS-MSG
               STRING 'Non-numeric data in USER-ID PIC 9(9): '
                      FUNCTION TRIM(WS-ID-IN) DELIMITED BY SIZE
                      INTO WS-MSG
               END-STRING
               CALL 'ABEND' USING BY CONTENT 'S0C7'
                                  BY REFERENCE WS-MSG RESPONSE
               EXIT PARAGRAPH
           END-IF

           MOVE FUNCTION NUMVAL(WS-ID-IN) TO USER-ID
           CALL 'USER-MODEL' USING BY CONTENT 'FIND'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD
           IF MODEL-STATUS NOT = '00' AND NOT = '23'
               PERFORM DATASET-FAILED
               EXIT PARAGRAPH
           END-IF
           IF MODEL-STATUS = '23'
               MOVE SPACES TO WS-MSG
               STRING 'No query results for model [USER-MODEL] '
                      FUNCTION TRIM(WS-ID-IN)
                      ' (VSAM status ' MODEL-STATUS ')'
                      DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               CALL 'ABEND' USING BY CONTENT '404'
                                  BY REFERENCE WS-MSG RESPONSE
               EXIT PARAGRAPH
           END-IF

           MOVE 0 TO VD-COUNT OF VIEW-DATA
           MOVE USER-ID TO WS-ID-ED
           MOVE FUNCTION TRIM(WS-ID-ED) TO WS-ID-TXT
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'USER-ID'
                                 WS-ID-TXT
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'USER-NAME'
                                 USER-NAME
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'USER-EMAIL'
                                 USER-EMAIL
           CALL 'VIEW-SET' USING VIEW-DATA
                                 BY CONTENT 'USER-CREATED-AT'
                                 USER-CREATED-AT
           CALL 'VIEW-RENDER' USING BY CONTENT 'users.show'
                                    BY REFERENCE VIEW-DATA RESPONSE.

      *> POST /users
       STORE-ACTION.
           CALL 'REQUEST-INPUT' USING REQUEST BY CONTENT 'name'
                                      BY REFERENCE WS-NAME
           CALL 'REQUEST-INPUT' USING REQUEST BY CONTENT 'email'
                                      BY REFERENCE WS-EMAIL
           MOVE 0 TO WS-AT
           INSPECT WS-EMAIL TALLYING WS-AT FOR ALL '@'

      *>   $request->validate(), the PIC clause edition.
           IF WS-NAME = SPACES OR WS-AT NOT = 1
              OR WS-NAME(61:1) NOT = SPACE
              OR WS-EMAIL(121:1) NOT = SPACE
               MOVE SPACES TO WS-MSG
               STRING 'NAME PIC X(60) is required. '
                      'EMAIL PIC X(120) needs exactly one @.'
                      DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               CALL 'ABEND' USING BY CONTENT '422'
                                  BY REFERENCE WS-MSG RESPONSE
               EXIT PARAGRAPH
           END-IF

           INITIALIZE USER-RECORD
           MOVE WS-NAME  TO USER-NAME
           MOVE WS-EMAIL TO USER-EMAIL
           CALL 'USER-MODEL' USING BY CONTENT 'CREATE'
                                   BY REFERENCE MODEL-STATUS
                                   USER-RECORD
           IF MODEL-STATUS NOT = '00'
               MOVE SPACES TO WS-MSG
               STRING 'Insert failed, VSAM status ' MODEL-STATUS
                      DELIMITED BY SIZE INTO WS-MSG
               END-STRING
               CALL 'ABEND' USING BY CONTENT 'S013'
                                  BY REFERENCE WS-MSG RESPONSE
               EXIT PARAGRAPH
           END-IF

           MOVE USER-ID TO WS-ID-ED
           MOVE SPACES TO WS-URL
           STRING '/users/' FUNCTION TRIM(WS-ID-ED)
                  DELIMITED BY SIZE INTO WS-URL
           END-STRING
           CALL 'RESPONSE-REDIRECT' USING RESPONSE WS-URL.

       DATASET-FAILED.
           MOVE SPACES TO WS-MSG
           STRING 'USERS dataset unavailable, VSAM status '
                  MODEL-STATUS DELIMITED BY SIZE INTO WS-MSG
           END-STRING
           CALL 'ABEND' USING BY CONTENT 'S013'
                              BY REFERENCE WS-MSG RESPONSE.
