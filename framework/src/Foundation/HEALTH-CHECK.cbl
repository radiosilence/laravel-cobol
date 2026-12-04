      *> GET /up - the health route Laravel registers in
      *> bootstrap/app.php, for load balancers and orchestrators.
      *> It answers 200 once a worker has booted the application.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HEALTH-CHECK.

       DATA DIVISION.
       LINKAGE SECTION.
       COPY REQUEST.
       COPY RESPONSE.

       PROCEDURE DIVISION USING REQUEST RESPONSE.
       MAIN-LINE.
           MOVE 'text/plain; charset=utf-8' TO RES-CONTENT-TYPE
           MOVE 'IEE114I APPLICATION UP' TO RES-BODY(1:22)
           MOVE X'0A' TO RES-BODY(23:1)
           MOVE 23 TO RES-BODY-LEN
           GOBACK.
