      *> ---------------------------------------------------------
      *> REQUEST - Illuminate\Http\Request, lovingly flattened.
      *> ---------------------------------------------------------
       01  REQUEST.
           05  REQ-METHOD             PIC X(8).
           05  REQ-PATH               PIC X(200).
           05  REQ-QUERY              PIC X(1000).
           05  REQ-BODY-LEN           PIC S9(9) COMP-5.
           05  REQ-BODY               PIC X(4000).
           05  REQ-RACF-USER          PIC X(8).
           05  REQ-ACTION             PIC X(30).
           05  REQ-PARAM-COUNT        PIC 9(2).
           05  REQ-PARAM OCCURS 5 TIMES.
               10  REQ-PARAM-NAME     PIC X(30).
               10  REQ-PARAM-VALUE    PIC X(100).
           05  REQ-INPUT-COUNT        PIC 9(2).
           05  REQ-INPUT OCCURS 20 TIMES.
               10  REQ-INPUT-NAME     PIC X(30).
               10  REQ-INPUT-VALUE    PIC X(200).
      *>   Names are stored in uppercase, as nature intended.
           05  REQ-HEADER-COUNT       PIC 9(2).
           05  REQ-HEADER OCCURS 32 TIMES.
               10  REQ-HEADER-NAME    PIC X(40).
               10  REQ-HEADER-VALUE   PIC X(512).
