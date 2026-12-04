      *> abort(404) - but we call it what it is: an ABEND.
      *>
      *>     CALL 'ABEND' USING BY CONTENT 'S0C7'
      *>                        BY CONTENT 'Something non-numeric'
      *>                        BY REFERENCE RESPONSE
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ABEND.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY VIEW-DATA.
       01  WS-CODE                    PIC X(4).
       01  WS-MESSAGE                 PIC X(200).
       01  WS-STATUS-TXT              PIC X(3).
       01  WS-TITLE                   PIC X(60).
       01  WS-MSGID                   PIC X(10).
       01  WS-HINT                    PIC X(200).
       01  WS-DUMP                    PIC X(2000).
       01  WS-DUMP-PTR                PIC 9(4).
       01  WS-MSG-LEN                 PIC 9(3).
       01  WS-OFF                     PIC 9(4).
       01  WS-B                       PIC 9(3).
       01  WS-N                       PIC 9(3).
       01  WS-HEX                     PIC X(16)
                                      VALUE '0123456789ABCDEF'.
       01  WS-HEX2                    PIC XX.
       01  WS-HI                      PIC 9(3).
       01  WS-LO                      PIC 9(3).
       01  WS-OFF-HEX                 PIC X(6).
       01  WS-CHARS                   PIC X(16).
       01  WS-CH                      PIC X.

       LINKAGE SECTION.
       01  LK-CODE                    PIC X ANY LENGTH.
       01  LK-MESSAGE                 PIC X ANY LENGTH.
       COPY RESPONSE.

       PROCEDURE DIVISION USING LK-CODE LK-MESSAGE RESPONSE.
       MAIN-LINE.
           MOVE LK-CODE TO WS-CODE
           MOVE LK-MESSAGE TO WS-MESSAGE
           EVALUATE WS-CODE
               WHEN '401'
                   MOVE 401 TO RES-STATUS
                   MOVE 'UNAUTHORIZED' TO WS-TITLE
                   MOVE 'ICH408I' TO WS-MSGID
                   MOVE 'Ask your RACF administrator. Bring coffee.'
                       TO WS-HINT
               WHEN '404'
                   MOVE 404 TO RES-STATUS
                   MOVE 'NOT FOUND' TO WS-TITLE
                   MOVE 'IEC130I' TO WS-MSGID
                   MOVE 'Check routes/WEB.cbl. Then check it again.'
                       TO WS-HINT
               WHEN '419'
                   MOVE 419 TO RES-STATUS
                   MOVE 'PAGE EXPIRED' TO WS-TITLE
                   MOVE 'IKJ56470I' TO WS-MSGID
                   MOVE 'Your batch window has closed. Add @csrf.'
                       TO WS-HINT
               WHEN '422'
                   MOVE 422 TO RES-STATUS
                   MOVE 'UNPROCESSABLE CONTENT' TO WS-TITLE
                   MOVE 'IGZ0035S' TO WS-MSGID
                   MOVE 'The data does not fit the PIC clause.'
                       TO WS-HINT
               WHEN 'S0C7'
                   MOVE 500 TO RES-STATUS
                   MOVE 'DATA EXCEPTION' TO WS-TITLE
                   MOVE 'IEA995I' TO WS-MSGID
                   MOVE 'Someone put letters in a PIC 9. Classic.'
                       TO WS-HINT
               WHEN 'S806'
                   MOVE 500 TO RES-STATUS
                   MOVE 'MODULE NOT FOUND' TO WS-TITLE
                   MOVE 'CSV003I' TO WS-MSGID
                   STRING 'Run cobtisan build, or hire someone '
                          'born before 1960.' DELIMITED BY SIZE
                          INTO WS-HINT
                   END-STRING
               WHEN OTHER
                   MOVE 500 TO RES-STATUS
                   MOVE 'SYSTEM ABEND' TO WS-TITLE
                   MOVE 'IEA995I' TO WS-MSGID
                   MOVE 'Have you tried IPL-ing it?' TO WS-HINT
           END-EVALUATE

           PERFORM BUILD-DUMP

           MOVE RES-STATUS TO WS-STATUS-TXT
           MOVE 0 TO VD-COUNT
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'CODE' WS-CODE
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'STATUS'
                                 WS-STATUS-TXT
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'TITLE'
                                 WS-TITLE
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'MSGID'
                                 WS-MSGID
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'MESSAGE'
                                 WS-MESSAGE
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'HINT' WS-HINT
           CALL 'VIEW-SET' USING VIEW-DATA BY CONTENT 'DUMP' WS-DUMP

           MOVE 'text/html; charset=utf-8' TO RES-CONTENT-TYPE
           CALL 'VIEW-RENDER' USING BY CONTENT 'errors.abend'
                                    BY REFERENCE VIEW-DATA RESPONSE
           GOBACK.

      *> A storage dump of the message. In ASCII, because EBCDIC
      *> was not available in this container. We apologize.
       BUILD-DUMP.
           MOVE SPACES TO WS-DUMP
           MOVE 1 TO WS-DUMP-PTR
           IF WS-MESSAGE = SPACES
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-MESSAGE TRAILING))
               TO WS-MSG-LEN
           PERFORM VARYING WS-OFF FROM 0 BY 16
                   UNTIL WS-OFF >= WS-MSG-LEN
               DIVIDE WS-OFF BY 256 GIVING WS-HI REMAINDER WS-N
               DIVIDE WS-N BY 16 GIVING WS-LO
               MOVE '000' TO WS-OFF-HEX(1:3)
               MOVE WS-HEX(WS-HI + 1:1) TO WS-OFF-HEX(4:1)
               MOVE WS-HEX(WS-LO + 1:1) TO WS-OFF-HEX(5:1)
               MOVE '0' TO WS-OFF-HEX(6:1)
               STRING WS-OFF-HEX '  ' DELIMITED BY SIZE
                   INTO WS-DUMP WITH POINTER WS-DUMP-PTR
               END-STRING
               MOVE SPACES TO WS-CHARS
               PERFORM VARYING WS-B FROM 1 BY 1 UNTIL WS-B > 16
                   IF WS-OFF + WS-B <= WS-MSG-LEN
                       MOVE WS-MESSAGE(WS-OFF + WS-B:1) TO WS-CH
                       MOVE WS-CH TO WS-CHARS(WS-B:1)
                       COMPUTE WS-N = FUNCTION ORD(WS-CH) - 1
                       DIVIDE WS-N BY 16 GIVING WS-HI
                           REMAINDER WS-LO
                       MOVE WS-HEX(WS-HI + 1:1) TO WS-HEX2(1:1)
                       MOVE WS-HEX(WS-LO + 1:1) TO WS-HEX2(2:1)
                   ELSE
                       MOVE '..' TO WS-HEX2
                   END-IF
                   STRING WS-HEX2 DELIMITED BY SIZE
                       INTO WS-DUMP WITH POINTER WS-DUMP-PTR
                   END-STRING
                   IF FUNCTION MOD(WS-B, 4) = 0
                       STRING ' ' DELIMITED BY SIZE
                           INTO WS-DUMP WITH POINTER WS-DUMP-PTR
                       END-STRING
                   END-IF
               END-PERFORM
               STRING ' *' WS-CHARS '*' X'0A' DELIMITED BY SIZE
                   INTO WS-DUMP WITH POINTER WS-DUMP-PTR
               END-STRING
           END-PERFORM.
