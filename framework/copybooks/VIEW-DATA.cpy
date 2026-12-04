      *> ---------------------------------------------------------
      *> VIEW-DATA - the array you would pass to view().
      *> MOVE 0 TO VD-COUNT empties it. VIEW-SET keeps VD-LEN, and
      *> nothing reads VD-VALUE past it.
      *> ---------------------------------------------------------
       01  VIEW-DATA.
           05  VD-COUNT               PIC S9(4) COMP-5.
           05  VD-ENTRY OCCURS 20 TIMES.
               10  VD-KEY             PIC X(30).
               10  VD-LEN             PIC S9(9) COMP-5.
               10  VD-VALUE           PIC X(16000).
