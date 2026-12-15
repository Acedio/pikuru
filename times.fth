REQUIRE std.fth

REQUIRE math.fth

\ A time is 6 tiles (words).
: TIME-RECORDS 2* DUP 2* + CELLS ;

6 CONSTANT TIME-RECORD-DIGITS

BANK@
LOWRAM BANK!
CREATE LEVEL-TIMES 3 TIME-RECORDS ALLOT
BANK!

\ This actually registers the tiles (digits).
: RECORD-TIME ( low-tile-addr index -- )
  TIME-RECORDS LEVEL-TIMES + \ Grab the time in question.
  1 TIME-RECORDS + 1- \ Start at the last character.
  TIME-RECORD-DIGITS 0 DO
    OVER @ OVER !
    2- SWAP 2- SWAP
  LOOP
;

: WRITE-TIME ( low-tile-addr index -- )
  TIME-RECORDS LEVEL-TIMES + \ Grab the time in question.
  1 TIME-RECORDS + 1- \ Start at the last character.
  TIME-RECORD-DIGITS 0 DO
    2DUP @ SWAP !
    2- SWAP 2- SWAP
  LOOP
  2DROP
;
