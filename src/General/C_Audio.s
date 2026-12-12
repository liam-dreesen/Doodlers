;; ## Manual audio ##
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



;; ## Audio using Famistudio Sound Engine ##
;; -- FAMISTUDIO SETTINGS --
FAMISTUDIO_CFG_EXTERNAL       = 1
; FAMISTUDIO_CFG_DPCM_SUPPORT   = 1
FAMISTUDIO_CFG_SFX_SUPPORT    = 1
FAMISTUDIO_CFG_SFX_STREAMS    = 4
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

.include "General/Music/famistudio_ca65.s" ; famistudio sound engine
.include "General/Music/SD_Music.s" ; music data
.include "General/Music/SD_Sfx.s" ; sfx data

;; -- SETTINGS --
SOUND_CHANNEL0 = FAMISTUDIO_SFX_CH0
SOUND_CHANNEL1 = FAMISTUDIO_SFX_CH1
SOUND_CHANNEL2 = FAMISTUDIO_SFX_CH2
SOUND_CHANNEL3 = FAMISTUDIO_SFX_CH3
;; -- SOUNDS INDECIES --
; To know which sound has which index, look in General/Music/sfx.s
PLAYER_JUMP_SOUND_INDEX = 0
PLAYER_DEATH_SOUND_INDEX = 1
ENEMY_SOUND_INDEX = 2
PLAYER_TRAMPOLINE_JUMP_SOUND_INDEX = 3
CLOUD_DISAPPEAR_SOUND_INDEX = 4
BUTTON_CHANGE_SOUND_INDEX = 5
BUTTON_PRESS_SOUND_INDEX = 6
;; -- MUSIC INDECIES --
GAMELOOP_MUSIC_INDEX = 0
MAIN_MENU_MUSIC_INDEX = 1

.proc init_sfx
    ldx #<sounds ; load lb of sounds into X
    ldy #>sounds ; load hb of sounds into Y
    jsr famistudio_sfx_init ; init sounds using famistudio sound endgine
.endproc
;; HOT TO USE!
; 1. Load sfx index into A
; 2. Load channel using SOUND_CHANNEL... (example: SOUND_CHANNEL0, SOUND_CHANNEL3) into X
; 3. Call play_sfx
; Example:
;     lda #PLAYER_JUMP_SOUND_INDEX
;     ldx #SOUND_CHANNEL0
;     jsr play_sfx
.proc play_sfx ; redirect function to famistudio_sfx_play
    jsr famistudio_sfx_play ; play sound of the given index
    rts
.endproc

;; HOT TO USE!
; 1. Load music index into A
; 3. Call play_music
; Example:
;     lda #GAMELOOP_MUSIC_INDEX
;     jsr play_music
.proc play_music
    pha ; push the sound index onto the stack

    ; reset APU_STATUS
    lda #%00000000
    sta APU_STATUS

    ; load music data address into X and Y
    ldx #<music_data_untitled
    ldy #>music_data_untitled

    lda #1
    jsr famistudio_init ; init famistudio

    ; play the music
    pla ; pull the music index from the stack
    jsr famistudio_music_play ; play the music of index 0

    rts
.endproc