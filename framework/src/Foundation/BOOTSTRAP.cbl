      *> bootstrap/app.php - registers the middleware and the
      *> routes. An Octane worker runs it once, before its first
      *> request; route:list runs it to have something to list.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. BOOTSTRAP.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ROUTES.
       COPY MIDDLEWARE.

       PROCEDURE DIVISION.
       MAIN-LINE.
           INITIALIZE ROUTE-TABLE
           INITIALIZE MIDDLEWARE-STACK
           CALL 'APP-KERNEL'
           CALL 'WEB-ROUTES'
           CALL 'API-ROUTES'
           CALL 'ROUTE-GET' USING BY CONTENT '/up'
                                  BY CONTENT 'HEALTH-CHECK'
                                  BY CONTENT 'INDEX'
           GOBACK.
