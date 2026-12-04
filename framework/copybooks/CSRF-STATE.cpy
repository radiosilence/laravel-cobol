      *> ---------------------------------------------------------
      *> CSRF-STATE - this request's CSRF token. EXTERNAL, so the
      *> kernel, CSRF-TOKEN and VERIFY-CSRF-TOKEN share it. The
      *> kernel clears it before every request, so a token never
      *> outlives the request that read or issued it.
      *> ---------------------------------------------------------
       01  CSRF-STATE IS EXTERNAL.
           05  CS-TOKEN               PIC X(64).
      *>   'Y' once CSRF-TOKEN has made a new one, which then needs
      *>   sending as a cookie.
           05  CS-ISSUED              PIC X.
