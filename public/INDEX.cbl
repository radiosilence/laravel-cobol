      *> public/INDEX.cbl - the front controller.
      *>
      *> Laravel:  php artisan octane:start
      *> Us:       build/index, which starts the Cobtane server in
      *>           framework/src/Server and serves until SIGTERM.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FRONT-CONTROLLER.

       PROCEDURE DIVISION.
       MAIN-LINE.
           CALL 'HTTP-SERVER'
           STOP RUN.
