      *> response()->json(...) - you bring the JSON, we bring the
      *> Content-Type. Serialization is left as an exercise for
      *> your AI agent.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RESPONSE-JSON.

       DATA DIVISION.
       LINKAGE SECTION.
       COPY RESPONSE.
       01  LK-JSON                    PIC X ANY LENGTH.

       PROCEDURE DIVISION USING RESPONSE LK-JSON.
       MAIN-LINE.
           MOVE 'application/json' TO RES-CONTENT-TYPE
           MOVE 0 TO RES-BODY-LEN
           IF LK-JSON NOT = SPACES
               MOVE FUNCTION LENGTH(FUNCTION TRIM(LK-JSON TRAILING))
                   TO RES-BODY-LEN
               IF RES-BODY-LEN > LENGTH OF RES-BODY
                   MOVE LENGTH OF RES-BODY TO RES-BODY-LEN
               END-IF
               MOVE LK-JSON(1:RES-BODY-LEN)
                   TO RES-BODY(1:RES-BODY-LEN)
           END-IF
           GOBACK.
