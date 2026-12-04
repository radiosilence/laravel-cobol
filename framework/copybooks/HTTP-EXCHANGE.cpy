      *> ---------------------------------------------------------
      *> HTTP-EXCHANGE - what HTTP-PARSER found in a buffer, and
      *> how RESPONSE-SEND should frame the answer.
      *> ---------------------------------------------------------
       01  HTTP-EXCHANGE.
           05  HX-STATUS              PIC X.
               88  HX-INCOMPLETE      VALUE 'I'.
               88  HX-COMPLETE        VALUE 'C'.
               88  HX-ERROR           VALUE 'E'.
      *>   Bytes of the buffer this request used, body included.
           05  HX-CONSUMED            PIC S9(9) COMP-5.
      *>   The status to answer with when HX-ERROR.
           05  HX-ERROR-STATUS        PIC 9(3).
           05  HX-MINOR-VERSION       PIC 9.
           05  HX-KEEP-ALIVE          PIC X.
               88  HX-KEEP            VALUE 'Y'.
           05  HX-HEAD                PIC X.
               88  HX-IS-HEAD         VALUE 'Y'.
           05  HX-EXPECT-CONTINUE     PIC X.
               88  HX-WANTS-CONTINUE  VALUE 'Y'.
      *>   An IMF-fixdate, refreshed by the worker once a second.
           05  HX-DATE                PIC X(29).
