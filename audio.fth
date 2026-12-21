REQUIRE std.fth

CODE __AUDIO-IMPORTS
  rts
  .include "tad-audio.inc"
  .include "audio.inc"
END-CODE

CODE AUDIO-INIT
  phx
  A8
  jsl Tad_Init
  A16
  plx
  rts
END-CODE

\ Once per frame.
CODE AUDIO-UPDATE
  phx
  A8
  jsl Tad_Process
  A16
  plx
  rts
END-CODE

CODE AUDIO-PLAY-SONG
  phx
  A8
  lda #1
  jsr Tad_LoadSong
  A16
  plx
  rts
END-CODE

CODE AUDIO-PLAY-CHIME
  phx
  A8
  lda #SFX::menu_select
  jsr Tad_QueueSoundEffect
  A16
  plx
  rts
END-CODE

CODE AUDIO-PLAY-READY
  phx
  A8
  lda #SFX::ready
  jsr Tad_QueueSoundEffect
  A16
  plx
  rts
END-CODE

CODE AUDIO-PLAY-GO
  phx
  A8
  lda #SFX::go
  jsr Tad_QueueSoundEffect
  A16
  plx
  rts
END-CODE

CODE AUDIO-PLAY-DROP
  phx
  A8
  lda #SFX::drop
  jsr Tad_QueueSoundEffect
  A16
  plx
  rts
END-CODE

CODE AUDIO-PLAY-DASH
  phx
  A8
  lda #SFX::dash
  jsr Tad_QueueSoundEffect
  A16
  plx
  rts
END-CODE

