      *> $request->header('X-Racf-User'). Names match in any case.
      *>
      *>     CALL 'REQUEST-HEADER' USING REQUEST
      *>                                 BY CONTENT 'Accept'
      *>                                 BY REFERENCE WS-ACCEPT
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REQUEST-HEADER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-NAME                    PIC X(40).
       01  WS-I                       PIC S9(9) COMP-5.

       LINKAGE SECTION.
       COPY REQUEST.
       01  LK-NAME                    PIC X ANY LENGTH.
       01  LK-VALUE                   PIC X ANY LENGTH.

       PROCEDURE DIVISION USING REQUEST LK-NAME LK-VALUE.
       MAIN-LINE.
           MOVE LK-NAME TO WS-NAME
           INSPECT WS-NAME CONVERTING 'abcdefghijklmnopqrstuvwxyz'
                                   TO 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
           MOVE SPACES TO LK-VALUE
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > REQ-HEADER-COUNT
               IF REQ-HEADER-NAME(WS-I) = WS-NAME
                   MOVE REQ-HEADER-VALUE(WS-I) TO LK-VALUE
                   GOBACK
               END-IF
           END-PERFORM
           GOBACK.
