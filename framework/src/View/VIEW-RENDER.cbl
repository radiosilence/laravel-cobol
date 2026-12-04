      *> return view('users.show', $data);
       IDENTIFICATION DIVISION.
       PROGRAM-ID. VIEW-RENDER.

       DATA DIVISION.
       LINKAGE SECTION.
       01  LK-VIEW                    PIC X ANY LENGTH.
       COPY VIEW-DATA.
       COPY RESPONSE.

       PROCEDURE DIVISION USING LK-VIEW VIEW-DATA RESPONSE.
       MAIN-LINE.
           MOVE 0 TO RES-BODY-LEN
           CALL 'VIEW-COMPILE' USING LK-VIEW VIEW-DATA
                                     RES-BODY RES-BODY-LEN
           GOBACK.
