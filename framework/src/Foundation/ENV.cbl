      *> env('KEY') - the process environment, which .env fills in
      *> the first time a key is missing from it.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ENV.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-KEY                     PIC X(100).
       01  WS-VALUE                   PIC X(400).
       01  WS-LOADED                  PIC X VALUE 'N'.

       LINKAGE SECTION.
       01  LK-KEY                     PIC X ANY LENGTH.
       01  LK-VALUE                   PIC X ANY LENGTH.

       PROCEDURE DIVISION USING LK-KEY LK-VALUE.
       MAIN-LINE.
           MOVE LK-KEY TO WS-KEY
           PERFORM READ-PROCESS-ENV
           IF WS-VALUE = SPACES AND WS-LOADED = 'N'
               MOVE 'Y' TO WS-LOADED
               CALL 'LOAD-ENVIRONMENT'
               PERFORM READ-PROCESS-ENV
           END-IF
           MOVE WS-VALUE TO LK-VALUE
           GOBACK.

       READ-PROCESS-ENV.
           MOVE SPACES TO WS-VALUE
           DISPLAY WS-KEY UPON ENVIRONMENT-NAME
           ACCEPT WS-VALUE FROM ENVIRONMENT-VALUE.
