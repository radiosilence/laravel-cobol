      *> app/Models/USER-MODEL.cbl - Eloquent, VSAM driver.
      *>
      *>   User::find($id)   CALL 'USER-MODEL' USING 'FIND'
      *>                          MODEL-STATUS USER-RECORD
      *>   User::all()       CALL 'USER-MODEL' USING 'ALL'
      *>                          MODEL-STATUS USER-RECORD
      *>                          USER-COLLECTION
      *>   User::create()    CALL 'USER-MODEL' USING 'CREATE'
      *>                          MODEL-STATUS USER-RECORD
      *>
      *> MODEL-STATUS is a real VSAM file status: '00' is fine,
      *> '23' is ModelNotFoundException, '35' means you forgot
      *> to run cobtisan migrate, '9L' means DB-LOCK failed.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. USER-MODEL.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT USERS-FILE ASSIGN TO DYNAMIC WS-PATH
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS UF-ID
               FILE STATUS IS WS-FS.

       DATA DIVISION.
       FILE SECTION.
       FD  USERS-FILE.
       01  USERS-FILE-REC.
           05  UF-ID                  PIC 9(9).
           05  FILLER                 PIC X(206).

       WORKING-STORAGE SECTION.
       01  WS-FS                      PIC XX.
       01  WS-IO-FS                   PIC XX.
       01  WS-PATH                    PIC X(200).
       01  WS-LOCK-FD                 PIC S9(9) COMP-5.
       01  WS-DB-DIR                  PIC X(150).
       01  WS-EOF                     PIC X.
       01  WS-MAX-ID                  PIC 9(9).
       01  WS-NOW                     PIC X(21).
       01  WS-OP                      PIC X(10).

       LINKAGE SECTION.
       01  LK-OP                      PIC X ANY LENGTH.
       01  MODEL-STATUS               PIC XX.
       COPY USER-RECORD.
       COPY USER-COLLECTION.

       PROCEDURE DIVISION USING LK-OP MODEL-STATUS
                                USER-RECORD USER-COLLECTION.
       MAIN-LINE.
           MOVE LK-OP TO WS-OP
           PERFORM RESOLVE-CONNECTION
           IF WS-OP = 'CREATE'
               CALL 'DB-LOCK' USING WS-PATH BY CONTENT 'EXCLUSIVE'
                                    BY REFERENCE WS-LOCK-FD
           ELSE
               CALL 'DB-LOCK' USING WS-PATH BY CONTENT 'SHARED'
                                    BY REFERENCE WS-LOCK-FD
           END-IF
           IF WS-LOCK-FD < 0
               MOVE '9L' TO MODEL-STATUS
               GOBACK
           END-IF
           EVALUATE WS-OP
               WHEN 'FIND'   PERFORM OP-FIND
               WHEN 'ALL'    PERFORM OP-ALL
               WHEN 'CREATE' PERFORM OP-CREATE
               WHEN OTHER    MOVE '9X' TO WS-FS
           END-EVALUATE
           CALL 'DB-LOCK' USING WS-PATH BY CONTENT 'RELEASE'
                                BY REFERENCE WS-LOCK-FD
           MOVE WS-FS TO MODEL-STATUS
           GOBACK.

       RESOLVE-CONNECTION.
           CALL 'ENV' USING BY CONTENT 'DB_DATABASE'
                            BY REFERENCE WS-DB-DIR
           IF WS-DB-DIR = SPACES
               MOVE 'database/data' TO WS-DB-DIR
           END-IF
           MOVE SPACES TO WS-PATH
           STRING WS-DB-DIR DELIMITED BY SPACE
                  '/USERS.dat' DELIMITED BY SIZE
                  INTO WS-PATH
           END-STRING.

       OP-FIND.
           OPEN INPUT USERS-FILE
           IF WS-FS NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE USER-ID TO UF-ID
           READ USERS-FILE INTO USER-RECORD
               KEY IS UF-ID
               INVALID KEY CONTINUE
           END-READ
           MOVE WS-FS TO WS-IO-FS
           CLOSE USERS-FILE
           MOVE WS-IO-FS TO WS-FS.

      *> A read that fails for any reason but the end of the file
      *> stops the loop with its status, rather than repeating.
       OP-ALL.
           MOVE 0 TO UC-COUNT
           OPEN INPUT USERS-FILE
           IF WS-FS NOT = '00'
               EXIT PARAGRAPH
           END-IF
           MOVE '00' TO WS-IO-FS
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y' OR UC-COUNT >= 100
               READ USERS-FILE NEXT RECORD INTO USER-RECORD
                   AT END MOVE 'Y' TO WS-EOF
                   NOT AT END
                       ADD 1 TO UC-COUNT
                       MOVE USER-RECORD TO UC-ITEM(UC-COUNT)
               END-READ
               IF WS-FS(1:1) NOT = '0' AND WS-FS NOT = '10'
                   MOVE WS-FS TO WS-IO-FS
                   MOVE 'Y' TO WS-EOF
               END-IF
           END-PERFORM
           CLOSE USERS-FILE
           MOVE WS-IO-FS TO WS-FS.

      *> The status of the WRITE is kept, because the CLOSE after it
      *> sets WS-FS again and would report a failed insert as '00'.
       OP-CREATE.
           OPEN I-O USERS-FILE
           IF WS-FS NOT = '00'
               EXIT PARAGRAPH
           END-IF
      *>   Auto-increment, the honest way: read everything.
           MOVE 0 TO WS-MAX-ID
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ USERS-FILE NEXT RECORD
                   AT END MOVE 'Y' TO WS-EOF
                   NOT AT END
                       IF UF-ID > WS-MAX-ID
                           MOVE UF-ID TO WS-MAX-ID
                       END-IF
               END-READ
               IF WS-FS(1:1) NOT = '0' AND WS-FS NOT = '10'
                   MOVE WS-FS TO WS-IO-FS
                   CLOSE USERS-FILE
                   MOVE WS-IO-FS TO WS-FS
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           COMPUTE USER-ID = WS-MAX-ID + 1
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO USER-CREATED-AT
           STRING WS-NOW(1:4) '-' WS-NOW(5:2) '-' WS-NOW(7:2) ' '
                  WS-NOW(9:2) ':' WS-NOW(11:2) ':' WS-NOW(13:2)
                  DELIMITED BY SIZE INTO USER-CREATED-AT
           END-STRING
           MOVE USER-RECORD TO USERS-FILE-REC
           WRITE USERS-FILE-REC
               INVALID KEY CONTINUE
           END-WRITE
           MOVE WS-FS TO WS-IO-FS
           CLOSE USERS-FILE
           IF WS-IO-FS NOT = '00'
               MOVE WS-IO-FS TO WS-FS
           END-IF.
