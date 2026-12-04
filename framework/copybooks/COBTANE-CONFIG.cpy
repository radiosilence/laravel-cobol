      *> ---------------------------------------------------------
      *> COBTANE-CONFIG - what the master hands each worker.
      *> Read from OCTANE_HOST, OCTANE_PORT and COBTANE_* at start-up.
      *> ---------------------------------------------------------
       01  COBTANE-CONFIG.
           05  OC-LISTEN-FD           PIC S9(9) COMP-5.
           05  OC-WORKER-ID           PIC S9(9) COMP-5.
           05  OC-WORKERS             PIC S9(9) COMP-5.
           05  OC-MAX-CONNECTIONS     PIC S9(9) COMP-5.
           05  OC-MAX-REQUESTS        PIC S9(9) COMP-5.
           05  OC-KEEPALIVE-TIMEOUT   PIC S9(9) COMP-5.
           05  OC-REQUEST-TIMEOUT     PIC S9(9) COMP-5.
           05  OC-SHUTDOWN-TIMEOUT    PIC S9(9) COMP-5.
           05  OC-SIGSET              PIC X(128).
