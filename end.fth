REQUIRE std.fth

REQUIRE audio.fth
REQUIRE cgram.fth
REQUIRE vram.fth
REQUIRE build/title.map.fth
REQUIRE joypad.fth
REQUIRE sin-lut.fth
REQUIRE scrolling-bg.fth
REQUIRE text-overlay.fth
REQUIRE math.fth
REQUIRE times.fth

BANK@
LOWRAM BANK!
CREATE END-TICKS 1 CELLS ALLOT
CREATE END-NMI-STATE 1 CELLS ALLOT
CREATE END-STATE 1 CELLS ALLOT
CREATE END-BOBBLE 1 CELLS ALLOT
BANK!

0 CONSTANT END-LOOP
1 CONSTANT END-DONE

BG3-SHADOW-TILEMAP 24 12 TILEMAP-XY CELLS + CONSTANT STAGE-0-TIME-LAST-DIGIT
BG3-SHADOW-TILEMAP 24 14 TILEMAP-XY CELLS + CONSTANT STAGE-1-TIME-LAST-DIGIT
BG3-SHADOW-TILEMAP 24 16 TILEMAP-XY CELLS + CONSTANT STAGE-2-TIME-LAST-DIGIT
BG3-SHADOW-TILEMAP 24 18 TILEMAP-XY CELLS + CONSTANT TOTAL-TIME-LAST-DIGIT

: END-NMI
  END-NMI-STATE @ CASE
    0 OF
      FADE-OUT IF
        1 END-NMI-STATE +!
      THEN
    ENDOF
    1 OF
      SCROLLING-BG-NMI IF
        1 END-NMI-STATE +!
      THEN
    ENDOF
    2 OF
      TEXT-OVERLAY-NMI IF
        1 END-NMI-STATE +!
      THEN
    ENDOF
    3 OF
      FADE-IN DROP

      \ Disable layer 1 and OBJ.
      0x00 0x11 BG-LAYER-ENABLE MASK!

      \ 8x8 tiles
      0x01   0x11   BG-MODE           MASK!

      \ Zero X shift for BG1
      0x00 0x210D C!
      0x00 0x210D C!
      \ Sin bobble for BG1 Y shift
      END-BOBBLE @
      DUP 0x210E C!
      HIBYTE 0x210E C!

      SCROLLING-BG-NMI DROP
      TEXT-OVERLAY-NMI DROP
    ENDOF
  ENDCASE
;

: COPY-END-TEXT
  TEXT"
          Nice work!!!          
                                
                                
       Level 1     123.45       
                                
       Level 2     123.45       
                                
       Level 3     123.45       
                                
       TOTAL       123.45       "

  PHK SWAP BG3-SHADOW-TILEMAP 0 9 TILEMAP-XY CELLS + 0 DMA0-WRAM-LONG-TRANSFER

  STAGE-0-TIME-LAST-DIGIT 0 WRITE-TIME
  STAGE-1-TIME-LAST-DIGIT 1 WRITE-TIME
  STAGE-2-TIME-LAST-DIGIT 2 WRITE-TIME
  \ Write the total.
  TOTAL-TIME-LAST-DIGIT 0 WRITE-TIME
  TOTAL-TIME-LAST-DIGIT STAGE-1-TIME-LAST-DIGIT ADD-TIMERS
  TOTAL-TIME-LAST-DIGIT STAGE-2-TIME-LAST-DIGIT ADD-TIMERS
;

: END-INIT
  0 END-NMI-STATE !
  0 END-TICKS !
  END-LOOP END-STATE !

  SCROLLING-BG-INIT

  TEXT-OVERLAY-INIT

  COPY-END-TEXT
;

( ticks -- )
: UPDATE-END-BOBBLE
  2* \ Slightly speed up our bobble.
  0xFF AND
  SIN-LUT \ Output ranges from 0x8001 to 0x7FFF
  2^12/
  10 + END-BOBBLE !
;

\ Returns TRUE when done with title.
: END-MAIN
  1 END-TICKS +!

  SCROLLING-BG-MAIN

  END-STATE @ CASE
    END-LOOP OF
      JOY1-PRESSED @ BUTTON-START AND 0<> IF
        AUDIO-PLAY-CHIME
        END-DONE END-STATE !
      THEN
      END-TICKS @ UPDATE-END-BOBBLE
    ENDOF
    END-DONE OF
      \ Extra state so the sound plays immediately.
      TRUE EXIT
    ENDOF
  ENDCASE

  FALSE
;
