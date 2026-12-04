      *> ---------------------------------------------------------
      *> RESPONSE - 64 000 bytes ought to be enough for anybody.
      *> ---------------------------------------------------------
       01  RESPONSE.
           05  RES-STATUS             PIC 9(3).
           05  RES-CONTENT-TYPE       PIC X(60).
           05  RES-HEADER-COUNT       PIC 9(2).
           05  RES-HEADER OCCURS 10 TIMES
                                      PIC X(200).
           05  RES-BODY-LEN           PIC S9(9) COMP-5.
           05  RES-BODY               PIC X(64000).
