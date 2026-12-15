REQUIRE std.fth

REQUIRE font.fth
REQUIRE math.fth

BANK@
LOWRAM BANK!
CREATE TIMER-ADD-DIGIT-CARRY 1 CELLS ALLOT
BANK!

\ Give text tiles priority over others. (bit 5 of $2105 ensures they show over
\ other backgrounds).
CHAR 0 ASCII-TO-TILE-OFFSET 0x2000 OR CONSTANT TEXT-TILE-0
CHAR 3 ASCII-TO-TILE-OFFSET 0x2000 OR CONSTANT TEXT-TILE-3
CHAR 6 ASCII-TO-TILE-OFFSET 0x2000 OR CONSTANT TEXT-TILE-6
CHAR 9 ASCII-TO-TILE-OFFSET 0x2000 OR CONSTANT TEXT-TILE-9
CHAR . ASCII-TO-TILE-OFFSET 0x2000 OR CONSTANT TEXT-TILE-.

\ Initialize the tiles to "0.00".
: INIT-TIMER ( last-tile-addr -- )
  TEXT-TILE-0 OVER !
  2 - TEXT-TILE-0 OVER !
  2 - TEXT-TILE-. OVER !
  2 - TEXT-TILE-0 OVER !
;

: INCR-TIMER-LOWEST ( addr -- done )
  DUP @

  DUP TEXT-TILE-0 = IF
    DROP TEXT-TILE-3 SWAP ! TRUE
  ;THEN

  DUP TEXT-TILE-3 = IF
    DROP TEXT-TILE-6 SWAP ! TRUE
  ;THEN

  TEXT-TILE-6 <> IF
    \ This is unexpected.
    DROP BREAKPOINT TRUE
  ;THEN

  TEXT-TILE-0 SWAP ! FALSE
;

: INCR-TIMER-DIGIT ( addr -- done )
  DUP @
  DUP 0xFF AND 0= IF \ Treat blanks like 0s.
    DROP TEXT-TILE-0
  THEN
  1+
  DUP TEXT-TILE-9 > IF
    DROP TEXT-TILE-0 SWAP ! FALSE
  ELSE
    SWAP ! TRUE
  THEN
;

\ Must increment by less than 10.
\ Note that this assumes the digit has already been initialized (between 0-9).
: INCR-TIMER-DIGIT-BY ( by addr -- done )
  TUCK @ +
  DUP TEXT-TILE-9 <= IF
    SWAP !
    TRUE
  ;THEN

  10 - SWAP ! FALSE
;


: INCR-TIMER-SECONDS ( seconds last-tile-addr -- )
  \ Skip past the decimals.
  6 -

  TUCK INCR-TIMER-DIGIT-BY IF
    DROP
  ;THEN

  2 - DUP INCR-TIMER-DIGIT IF
    DROP
  ;THEN

  2 - DUP INCR-TIMER-DIGIT IF
    \ TODO: Maybe just have this max out? This just wraps for now.
    DROP
  ;THEN
;

\ Assumes 30FPS, so increments by 0.033333 each time.
: INCR-TIMER ( last-tile-addr -- )
  DUP INCR-TIMER-LOWEST IF
    DROP
  ;THEN

  2 - DUP INCR-TIMER-DIGIT IF
    DROP
  ;THEN

  \ Skip the decimal.
  4 - DUP INCR-TIMER-DIGIT IF
    DROP
  ;THEN

  2 - DUP INCR-TIMER-DIGIT IF
    DROP
  ;THEN

  2 - DUP INCR-TIMER-DIGIT IF
    \ TODO: Maybe just have this max out? This just wraps for now.
    DROP
  ;THEN
;

: DIGIT-OR-ZERO ( value -- value-or-zero-if-non-digit )
  DUP TEXT-TILE-0 < OVER TEXT-TILE-9 > OR IF
    DROP TEXT-TILE-0
  THEN
;

\ Sets TIMER-ADD-DIGIT-CARRY to the carry result.
: ADD-TIME-DIGIT ( to-addr from-addr -- )
  \ Get the from digit value.
  @ DIGIT-OR-ZERO TEXT-TILE-0 -
  OVER @ DIGIT-OR-ZERO +
  TIMER-ADD-DIGIT-CARRY @ IF
    1+
  THEN
  DUP TEXT-TILE-9 > IF
    10 -
    TRUE TIMER-ADD-DIGIT-CARRY !
  ELSE
    FALSE TIMER-ADD-DIGIT-CARRY !
  THEN
  SWAP !
;

: ADD-TIMERS ( to-addr from-addr -- )
  FALSE TIMER-ADD-DIGIT-CARRY !
  6 0 DO
    2DUP
    I 2 = IF
      \ Don't add the decimal points.
      2DROP
    ELSE
      ADD-TIME-DIGIT
    THEN
    2- SWAP 2- SWAP
  LOOP
  DROP
  \ Handle overflow to a new final digit.
  TIMER-ADD-DIGIT-CARRY @ IF
    DUP @ DIGIT-OR-ZERO 1+
    SWAP !
  ELSE
    DROP
  THEN
;
