0 BANK!

REQUIRE snes-std.fth
REQUIRE std.fth

REQUIRE audio.fth
REQUIRE joypad.fth
REQUIRE oam.fth
REQUIRE vram.fth
REQUIRE stage.fth
REQUIRE title.fth
REQUIRE end.fth


BANK@
LOWRAM BANK!
CREATE MISSED-FRAMES 1 CELLS ALLOT
BANK!

BANK@
LOWRAM BANK!
CREATE NMI-READY 1 CELLS ALLOT
CREATE NMI-SKIP-FRAME 1 CELLS ALLOT
CREATE NMI-STATE 1 CELLS ALLOT
CREATE GAME-STATE 1 CELLS ALLOT
BANK!

0 CONSTANT GAME-STATE-TITLE
1 CONSTANT GAME-STATE-STAGE
2 CONSTANT GAME-STATE-END

: SNES-NMI
  \ Skip every other frame for 30FPS.
  NMI-SKIP-FRAME @ IF
    FALSE NMI-SKIP-FRAME !
  ;THEN

  NMI-READY @ 0= IF
    \ We missed a frame.
    BREAKPOINT
    1 MISSED-FRAMES +!
    EXIT
  THEN

  \ Only reset the frame skip if the frame was actually ready on time. If we do
  \ miss a frame we should try and run it immediately instead of waiting for the
  \ next 30FPS frame.
  TRUE NMI-SKIP-FRAME !

  FALSE NMI-READY !

  NMI-STATE @ CASE
    0 OF
      \ Disable all layers initially.
      0x00 BG-LAYER-ENABLE C!
      \ Set Mode 1 BG3 high priority (0x.9), BG1 BG2 BG3 tile size 16x16 (0x7.)
      0x79 BG-MODE C!

      \ Minimum screen brightness
      0x0F SET-SCREEN-BRIGHTNESS

      1 NMI-STATE +!
    ENDOF
    1 OF
      GAME-STATE @ CASE
        \ Check STAGE first to make it slightly faster ^^;
        GAME-STATE-STAGE OF
          STAGE-NMI
        ENDOF
        GAME-STATE-TITLE OF
          TITLE-NMI
        ENDOF
        GAME-STATE-END OF
          END-NMI
        ENDOF
      ENDCASE
    ENDOF
  ENDCASE

  \ Wait for copying until the subcomponents had a chance to modify.
  COPY-BASE-REGISTERS
;

: SNES-MAIN
  FALSE NMI-READY !
  TRUE NMI-SKIP-FRAME !
  0 NMI-STATE !
  GAME-STATE-TITLE GAME-STATE !
  0 MISSED-FRAMES !

  INIT-BASE-REGISTERS

  INIT-JOYPAD

  ZERO-SHADOW-TILEMAPS

  AUDIO-INIT
  NMI-ENABLE

  ZERO-OAM

  GAME-STATE @ CASE
    GAME-STATE-TITLE OF
      TITLE-INIT
    ENDOF
    GAME-STATE-STAGE OF
      STAGE-INIT
    ENDOF
    GAME-STATE-END OF
      END-INIT
    ENDOF
  ENDCASE

  AUDIO-PLAY-SONG

  0
  BEGIN
    1+

    READ-JOY1

    GAME-STATE @ CASE
      GAME-STATE-TITLE OF
        TITLE-MAIN IF
          STAGE-INIT
          GAME-STATE-STAGE GAME-STATE !
        THEN
      ENDOF
      GAME-STATE-STAGE OF
        STAGE-MAIN IF
          END-INIT
          GAME-STATE-END GAME-STATE !
        THEN
      ENDOF
      GAME-STATE-END OF
        END-MAIN IF
          TITLE-INIT
          GAME-STATE-TITLE GAME-STATE !
        THEN
      ENDOF
    ENDCASE

    AUDIO-UPDATE

    TRUE NMI-READY !
    BEGIN
      NMI-WAIT
    NMI-READY @ 0= UNTIL
  FALSE UNTIL
;
