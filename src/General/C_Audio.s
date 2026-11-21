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
    ldy #0 ; byte index
    @loop:
        lda (sound_address), y
        sta APU_NOISE, y
        iny
        cpy #4
        bne @loop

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