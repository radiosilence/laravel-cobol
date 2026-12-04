      *> The Blade compiler. Supports:
      *>   {{ KEY }}     escaped output
      *>   {!! KEY !!}   raw output
      *>   @csrf         the hidden _token field
      *>   @livewireScripts   PF keys: F3 exit, F7/F8 scroll,
      *>                      F12 cancel. F5 is your browser.
      *> resources/views/users/show.blade.html  <-  'users.show'
      *>
      *> With APP_ENV=production each worker reads a template once
      *> and keeps it, as view:cache does; a reload picks up new
      *> ones. Otherwise every render reads the file, so an edit
      *> shows on the next request.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. VIEW-COMPILE.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *> O_RDONLY + O_CLOEXEC
       78  OPEN-FLAGS                 VALUE 524288.
       78  MAX-TEMPLATE               VALUE 65536.
       78  MAX-CACHED                 VALUE 64.
       01  WS-CACHING                 PIC X VALUE SPACE.
       01  WS-APP-ENV                 PIC X(40).
       01  WS-CACHE-COUNT             PIC S9(9) COMP-5 VALUE 0.
       01  WS-CACHE.
           05  VC-ENTRY OCCURS 64 TIMES.
               10  VC-VIEW            PIC X(100).
               10  VC-PTR             USAGE POINTER.
               10  VC-LEN             PIC S9(9) COMP-5.
       01  WS-FILE-BUF                PIC X(65536).
       01  WS-TPL-LEN                 PIC S9(9) COMP-5.
       01  WS-POS                     PIC S9(9) COMP-5.
       01  WS-FD                      PIC S9(9) COMP-5.
       01  WS-GOT                     PIC S9(9) COMP-5.
       01  WS-RC                      PIC S9(9) COMP-5.
       01  WS-P                       USAGE POINTER.
       01  WS-READ-LEN                PIC S9(18) COMP-5.
       01  WS-REC-LEN                 PIC S9(9) COMP-5.
       01  WS-VIEW                    PIC X(100).
       01  WS-VIEW-DIR                PIC X(100).
       01  WS-PATH                    PIC X(200).
       01  WS-LINE                    PIC X(1004).
       01  WS-LEN                     PIC S9(9) COMP-5.
       01  WS-I                       PIC S9(9) COMP-5.
       01  WS-J                       PIC S9(9) COMP-5.
       01  WS-K                       PIC S9(9) COMP-5.
       01  WS-RUN                     PIC S9(9) COMP-5.
       01  WS-REST                    PIC S9(9) COMP-5.
       01  WS-KEY                     PIC X(30).
       01  WS-ESCAPE                  PIC X.
       01  WS-VAL-LEN                 PIC S9(9) COMP-5.
       01  WS-C                       PIC S9(9) COMP-5.
       01  WS-CAP                     PIC S9(9) COMP-5.
       01  WS-OUT-LEN                 PIC S9(9) COMP-5.
       01  WS-APP-KEY                 PIC X(100).
       01  WS-BUF                     PIC X(200).
       01  WS-BUF-LEN                 PIC S9(9) COMP-5.

       LINKAGE SECTION.
       01  LK-TPL                     PIC X(65536).
       01  LK-VIEW                    PIC X ANY LENGTH.
       COPY VIEW-DATA.
       01  LK-OUT                     PIC X ANY LENGTH.
       01  LK-OUT-LEN                 PIC S9(9) COMP-5.

       PROCEDURE DIVISION USING LK-VIEW VIEW-DATA
                                LK-OUT LK-OUT-LEN.
       MAIN-LINE.
           MOVE FUNCTION LENGTH(LK-OUT) TO WS-CAP
           MOVE 0 TO WS-OUT-LEN
           MOVE LK-VIEW TO WS-VIEW
           IF WS-CACHING = SPACE
               CALL 'ENV' USING BY CONTENT 'APP_ENV'
                                BY REFERENCE WS-APP-ENV
               IF WS-APP-ENV = 'production'
                   MOVE 'Y' TO WS-CACHING
               ELSE
                   MOVE 'N' TO WS-CACHING
               END-IF
           END-IF

           PERFORM LOAD-TEMPLATE
           IF WS-TPL-LEN < 0
               MOVE SPACES TO WS-BUF
               STRING 'View [' FUNCTION TRIM(LK-VIEW)
                      '] not found.' DELIMITED BY SIZE
                      INTO WS-BUF
               END-STRING
               PERFORM APPEND-BUF
               MOVE WS-OUT-LEN TO LK-OUT-LEN
               GOBACK
           END-IF

      *>   One line at a time, as LINE SEQUENTIAL would read them.
           MOVE 1 TO WS-POS
           PERFORM UNTIL WS-POS > WS-TPL-LEN
               COMPUTE WS-REST = WS-TPL-LEN - WS-POS + 1
               MOVE 0 TO WS-REC-LEN
               INSPECT LK-TPL(WS-POS:WS-REST) TALLYING WS-REC-LEN
                   FOR CHARACTERS BEFORE INITIAL X'0A'
               PERFORM COMPILE-LINE
               COMPUTE WS-POS = WS-POS + WS-REC-LEN + 1
           END-PERFORM
           MOVE WS-OUT-LEN TO LK-OUT-LEN
           GOBACK.

      *> Points LK-TPL at the template's text and sets WS-TPL-LEN,
      *> or -1 when there is no such view.
       LOAD-TEMPLATE.
           IF WS-CACHING = 'Y'
               PERFORM VARYING WS-K FROM 1 BY 1
                       UNTIL WS-K > WS-CACHE-COUNT
                   IF VC-VIEW(WS-K) = WS-VIEW
                       SET ADDRESS OF LK-TPL TO VC-PTR(WS-K)
                       MOVE VC-LEN(WS-K) TO WS-TPL-LEN
                       EXIT PARAGRAPH
                   END-IF
               END-PERFORM
           END-IF

           MOVE WS-VIEW TO WS-VIEW-DIR
           INSPECT WS-VIEW-DIR REPLACING ALL '.' BY '/'
           MOVE SPACES TO WS-PATH
           STRING 'resources/views/'   DELIMITED BY SIZE
                  WS-VIEW-DIR          DELIMITED BY SPACE
                  '.blade.html'        DELIMITED BY SIZE
                  X'00'                DELIMITED BY SIZE
                  INTO WS-PATH
           END-STRING
           MOVE -1 TO WS-TPL-LEN
           CALL 'open' USING BY REFERENCE WS-PATH
                             BY VALUE OPEN-FLAGS
               RETURNING WS-FD
           IF WS-FD < 0
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-TPL-LEN
           PERFORM FOREVER
               SET WS-P TO ADDRESS OF WS-FILE-BUF
               SET WS-P UP BY WS-TPL-LEN
               COMPUTE WS-READ-LEN = MAX-TEMPLATE - WS-TPL-LEN
               IF WS-READ-LEN = 0
                   EXIT PERFORM
               END-IF
               CALL 'read' USING BY VALUE WS-FD BY VALUE WS-P
                                 BY VALUE WS-READ-LEN
                   RETURNING WS-GOT
               IF WS-GOT <= 0
                   EXIT PERFORM
               END-IF
               ADD WS-GOT TO WS-TPL-LEN
           END-PERFORM
           CALL 'close' USING BY VALUE WS-FD RETURNING WS-RC
           SET ADDRESS OF LK-TPL TO ADDRESS OF WS-FILE-BUF

           IF WS-CACHING = 'Y' AND WS-CACHE-COUNT < MAX-CACHED
              AND WS-TPL-LEN > 0
               ADD 1 TO WS-CACHE-COUNT
               MOVE WS-VIEW TO VC-VIEW(WS-CACHE-COUNT)
               MOVE WS-TPL-LEN TO VC-LEN(WS-CACHE-COUNT)
               ALLOCATE WS-TPL-LEN CHARACTERS
                   RETURNING VC-PTR(WS-CACHE-COUNT)
               SET ADDRESS OF LK-TPL TO VC-PTR(WS-CACHE-COUNT)
               MOVE WS-FILE-BUF(1:WS-TPL-LEN)
                   TO LK-TPL(1:WS-TPL-LEN)
           END-IF.

      *> Text up to the next { is copied in one move; only a {
      *> needs a closer look.
       COMPILE-LINE.
           MOVE FUNCTION MIN(WS-REC-LEN, 1000) TO WS-LEN
           PERFORM UNTIL WS-LEN = 0
                   OR (LK-TPL(WS-POS + WS-LEN - 1:1) NOT = SPACE
                   AND LK-TPL(WS-POS + WS-LEN - 1:1) NOT = X'0D')
               SUBTRACT 1 FROM WS-LEN
           END-PERFORM
           IF WS-LEN = 0
               PERFORM APPEND-NEWLINE
               EXIT PARAGRAPH
           END-IF
           MOVE LK-TPL(WS-POS:WS-LEN) TO WS-LINE
           PERFORM CHECK-DIRECTIVE
           IF WS-I = 0
               EXIT PARAGRAPH
           END-IF

           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > WS-LEN
               COMPUTE WS-REST = WS-LEN - WS-I + 1
               MOVE 0 TO WS-RUN
               INSPECT WS-LINE(WS-I:WS-REST) TALLYING WS-RUN
                   FOR CHARACTERS BEFORE INITIAL '{'
               IF WS-RUN > 0
                   MOVE WS-RUN TO WS-BUF-LEN
                   PERFORM APPEND-RUN
                   ADD WS-RUN TO WS-I
               ELSE
                   EVALUATE TRUE
                       WHEN WS-LINE(WS-I:3) = '{!!'
                           MOVE 'N' TO WS-ESCAPE
                           PERFORM EMIT-RAW-TAG
                       WHEN WS-LINE(WS-I:2) = '{{'
                           MOVE 'Y' TO WS-ESCAPE
                           PERFORM EMIT-ECHO-TAG
                       WHEN OTHER
                           MOVE 1 TO WS-BUF-LEN
                           PERFORM APPEND-RUN
                           ADD 1 TO WS-I
                   END-EVALUATE
               END-IF
           END-PERFORM
           PERFORM APPEND-NEWLINE.

      *> A line that is only a directive, indented or not, becomes
      *> what the directive stands for. Sets WS-I to 0 when it did.
       CHECK-DIRECTIVE.
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > WS-LEN OR WS-LINE(WS-I:1) NOT = SPACE
               ADD 1 TO WS-I
           END-PERFORM
           EVALUATE TRUE
               WHEN WS-LEN - WS-I + 1 = 5
                    AND WS-LINE(WS-I:5) = '@csrf'
                   PERFORM EMIT-CSRF
                   PERFORM APPEND-NEWLINE
                   MOVE 0 TO WS-I
               WHEN WS-LEN - WS-I + 1 = 16
                    AND WS-LINE(WS-I:16) = '@livewireScripts'
                   PERFORM EMIT-LIVEWIRE
                   MOVE 0 TO WS-I
           END-EVALUATE.

       EMIT-ECHO-TAG.
           PERFORM VARYING WS-J FROM WS-I BY 1
                   UNTIL WS-J > WS-LEN OR WS-LINE(WS-J:2) = '}}'
           END-PERFORM
           IF WS-J > WS-LEN OR WS-J - WS-I < 3
               MOVE 1 TO WS-BUF-LEN
               PERFORM APPEND-RUN
               ADD 1 TO WS-I
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION TRIM(WS-LINE(WS-I + 2:WS-J - WS-I - 2))
               TO WS-KEY
           PERFORM EMIT-VALUE
           COMPUTE WS-I = WS-J + 2.

       EMIT-RAW-TAG.
           PERFORM VARYING WS-J FROM WS-I BY 1
                   UNTIL WS-J > WS-LEN OR WS-LINE(WS-J:3) = '!!}'
           END-PERFORM
           IF WS-J > WS-LEN OR WS-J - WS-I < 4
               MOVE 1 TO WS-BUF-LEN
               PERFORM APPEND-RUN
               ADD 1 TO WS-I
               EXIT PARAGRAPH
           END-IF
           MOVE FUNCTION TRIM(WS-LINE(WS-I + 3:WS-J - WS-I - 3))
               TO WS-KEY
           PERFORM EMIT-VALUE
           COMPUTE WS-I = WS-J + 3.

       EMIT-VALUE.
           PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > VD-COUNT OR VD-KEY(WS-K) = WS-KEY
           END-PERFORM
           IF WS-K > VD-COUNT
               EXIT PARAGRAPH
           END-IF
           MOVE VD-LEN(WS-K) TO WS-VAL-LEN
           IF WS-VAL-LEN <= 0
               EXIT PARAGRAPH
           END-IF
           IF WS-ESCAPE = 'N'
               IF WS-OUT-LEN + WS-VAL-LEN <= WS-CAP
                   MOVE VD-VALUE(WS-K)(1:WS-VAL-LEN)
                       TO LK-OUT(WS-OUT-LEN + 1:WS-VAL-LEN)
                   ADD WS-VAL-LEN TO WS-OUT-LEN
               END-IF
               EXIT PARAGRAPH
           END-IF
      *>   e(), as htmlspecialchars with ENT_QUOTES does it.
           PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > WS-VAL-LEN
               EVALUATE VD-VALUE(WS-K)(WS-C:1)
                   WHEN '<'
                       MOVE '&lt;' TO WS-BUF
                       MOVE 4 TO WS-BUF-LEN
                   WHEN '>'
                       MOVE '&gt;' TO WS-BUF
                       MOVE 4 TO WS-BUF-LEN
                   WHEN '&'
                       MOVE '&amp;' TO WS-BUF
                       MOVE 5 TO WS-BUF-LEN
                   WHEN '"'
                       MOVE '&quot;' TO WS-BUF
                       MOVE 6 TO WS-BUF-LEN
                   WHEN ''''
                       MOVE '&#039;' TO WS-BUF
                       MOVE 6 TO WS-BUF-LEN
                   WHEN OTHER
                       MOVE VD-VALUE(WS-K)(WS-C:1) TO WS-BUF(1:1)
                       MOVE 1 TO WS-BUF-LEN
               END-EVALUATE
               PERFORM APPEND-BUF-N
           END-PERFORM.

       EMIT-CSRF.
           CALL 'ENV' USING BY CONTENT 'APP_KEY' BY REFERENCE WS-APP-KEY
           MOVE SPACES TO WS-BUF
           STRING '<input type="hidden" name="_token" value="'
                  DELIMITED BY SIZE
                  FUNCTION TRIM(WS-APP-KEY) DELIMITED BY SIZE
                  '">' DELIMITED BY SIZE
                  INTO WS-BUF
           END-STRING
           PERFORM APPEND-BUF.

      *> Livewire for 3270 and 5250 terminals. The server pushes
      *> nothing; the user presses a key. Very enterprise.
       EMIT-LIVEWIRE.
           MOVE '<script>' TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '/* Livewire for 3270 and 5250 terminals. */'
               TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '/* F5 refreshes. Your browser shipped it. */'
               TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE 'addEventListener("keydown", function (e) {'
               TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '  var x = document.querySelector("[data-pf=exit]");'
               TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '  var pf = {' TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '    F3: function () { if (x) location = x.href; },'
               TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '    F7: function () { scrollBy(0, -innerHeight); },'
               TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '    F8: function () { scrollBy(0, innerHeight); },'
               TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '    F12: function () { history.back(); }' TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '  }[e.key];' TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '  if (pf) { e.preventDefault(); pf(); }' TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '});' TO WS-BUF
           PERFORM APPEND-JS-LINE
           MOVE '</script>' TO WS-BUF
           PERFORM APPEND-JS-LINE.

       APPEND-JS-LINE.
           PERFORM APPEND-BUF
           PERFORM APPEND-NEWLINE.

      *> Appends WS-BUF-LEN bytes of the line from WS-I.
       APPEND-RUN.
           IF WS-OUT-LEN + WS-BUF-LEN <= WS-CAP
               MOVE WS-LINE(WS-I:WS-BUF-LEN)
                   TO LK-OUT(WS-OUT-LEN + 1:WS-BUF-LEN)
               ADD WS-BUF-LEN TO WS-OUT-LEN
           END-IF.

       APPEND-NEWLINE.
           IF WS-OUT-LEN < WS-CAP
               ADD 1 TO WS-OUT-LEN
               MOVE X'0A' TO LK-OUT(WS-OUT-LEN:1)
           END-IF.

       APPEND-BUF.
           MOVE FUNCTION LENGTH(FUNCTION TRIM(WS-BUF TRAILING))
               TO WS-BUF-LEN
           PERFORM APPEND-BUF-N.

       APPEND-BUF-N.
           IF WS-OUT-LEN + WS-BUF-LEN <= WS-CAP
               MOVE WS-BUF(1:WS-BUF-LEN)
                   TO LK-OUT(WS-OUT-LEN + 1:WS-BUF-LEN)
               ADD WS-BUF-LEN TO WS-OUT-LEN
           END-IF.
