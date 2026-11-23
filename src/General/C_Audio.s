.proc init_apu
    ldy #$13
@loop:
    lda @regs,y
    sta $4000,y
    dey
    bpl @loop

    ;master control
    lda #%00011111
    sta APU_STATUS

    ;frame counter
    lda #$40
    sta APU_FRAMECOUNTER

    rts

@regs: ; default sound values
    .byte $30,$08,$00,$00
    .byte $30,$08,$00,$00
    .byte $80,$00,$00,$00
    .byte $30,$00,$00,$00
    .byte $00,$00,$00,$00
.endproc


.proc play_pulse1_sound
    ; rts
    ldy #0 ; byte index
    @loop:
        lda (sound_address), y
        sta APU_PULSE1, y
        iny
        cpy #4
        bne @loop

    rts
.endproc
.proc play_pulse2_sound
    ldy #0 ; byte index
    @loop:
        lda (sound_address), y
        sta APU_PULSE2, y
        iny
        cpy #4
        bne @loop

    rts
.endproc
.proc play_triangle_sound
    ldy #0 ; byte index
    @loop:
        lda (sound_address), y
        sta APU_TRIANGLE, y
        iny
        cpy #4
        bne @loop

    rts
.endproc
.proc play_noise_sound
    rts
    ldy #0 ; byte index
    @loop:
        lda (sound_address), y
        sta APU_NOISE, y
        iny
        cpy #4
        bne @loop

    rts
.endproc

;; FAMISTUDIO SETTINGS
FAMISTUDIO_CFG_EXTERNAL       = 1
; FAMISTUDIO_CFG_DPCM_SUPPORT   = 1
; FAMISTUDIO_CFG_SFX_SUPPORT    = 1
; FAMISTUDIO_CFG_SFX_STREAMS    = 2
; FAMISTUDIO_CFG_EQUALIZER      = 1
; FAMISTUDIO_EXP_VRC6             = 1
FAMISTUDIO_USE_RELEASE_NOTES    = 1
FAMISTUDIO_USE_VOLUME_TRACK     = 1
FAMISTUDIO_USE_VOLUME_SLIDES    = 1
FAMISTUDIO_USE_PITCH_TRACK      = 1
FAMISTUDIO_USE_SLIDE_NOTES      = 1
FAMISTUDIO_USE_VIBRATO          = 1
FAMISTUDIO_USE_ARPEGGIO         = 1
FAMISTUDIO_USE_DUTYCYCLE_EFFECT = 1
FAMISTUDIO_CFG_SMOOTH_VIBRATO = 1
; FAMISTUDIO_USE_DELTA_COUNTER  = 1
; FAMISTUDIO_DPCM_OFF           = $e000
.define FAMISTUDIO_CA65_ZP_SEGMENT   ZEROPAGE
.define FAMISTUDIO_CA65_RAM_SEGMENT  BSS
.define FAMISTUDIO_CA65_CODE_SEGMENT CODE
.include "General/Music/famistudio_ca65.s"
.include "General/Music/music.s"
.proc play_music
    ; reset APU_STATUS
    lda #%00000000
    sta APU_STATUS

    ; load music data address into X and Y
    ldx #<music_data_untitled
    ldy #>music_data_untitled

    ; init famistudio
    lda #1
    jsr famistudio_init

    ; play the music
    lda #0
    jsr famistudio_music_play

    rts
.endproc

;; HOW TO CREATE SOUND BYTES!!!
; Each sound type consists of 4 bytes! So create sound info like this:
; sound_name: ; TYPE
;     .byte b1, b2, b3, b4
; Each sound type has different parameters in each byte
; (for more info about each byte go to https://www.nesdev.org/wiki/APU)
player_jump_sound: ; PULSE
	.byte $84,$DF,$FF,$21
player_death_sound: ; NOISE
	.byte $14,$00,$05,$20