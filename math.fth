REQUIRE std.fth

: 2^12/
  HIBYTE LSR LSR LSR LSR \ Shift right 12 bits
  DUP 0x0008 AND 0<> IF 0xFFF0 OR THEN \ Sign extend.
;

: 2- 2 - ;

: 16/ 2/ 2/ 2/ 2/ ; LABEL DIV16
