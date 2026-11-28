;*****************************************************************
; Functions
;*****************************************************************

; Call this function to end the game
.proc end_game
    ; jsr init_apu
    jsr famistudio_music_stop
    
    lda #PLAYER_DEATH_SOUND_INDEX
    ldx #CHANNEL_NOISE
    jsr play_sfx

    ;put player on top of the screen
    lda #0
    sta player_y

    lda #5
    sta player_velocity

    lda game_info ; load game_info into A
    ora #%00110000 ; set E and e to 1
    sta game_info ; store changes into game_info

    lda refresh_platform_param ; in case platform row set for refreshing in game loop -> set byte B of -BNXXXXX to not refresh (V-blanc function will ignore refreshing of row)
    and #%00111111
    sta refresh_platform_param

    ;Tells the game to redraw everything
    lda #2
    sta nmi_ready
    
    rts
.endproc

.proc update_end_screen
    lda game_info ; load game_info into A
    asl ; shift left to get S into the carry
    asl ; shift left to get s into the carry
    asl ; shift left to get E into the carry
    bcc end

update:
    lda input_buffer ; load the input into A
    and #PAD_START ; apply PAD_A as a mask
    cmp #PAD_START ; compare it to PAD_A
    bne :+ ; if it's not equal, A wasn't pressed
        ; else A is pressed
        lda game_info ; load game_info into A
        and #%11001111 ; set E and e to 0
        sta game_info ; store changes into game_info

        jsr start_gameplay_loop ;If button was pressed, go to gameplay loop
    :

    lda player_y ; load player_y into A
    cmp #240 ; compare top 240 (y value to hide the sprite)
    beq :++ ; if it equals to 240, skip this part
        ; otherwise player falls down
        lda player_y ; load player_y into A
        clc ; clear carry
        adc player_velocity ; add the player velocity
        bcc :+ ; if player_y has overflown, put it to hiding value of 240
            lda #240 ; load 240 into A
            ; sta player_y ; store it into player_y
        :
        sta player_y  ; store changes into player_y

        jsr update_player_sprite ; update the player sprite
    :

end:
    rts
.endproc


.proc draw_end_screen
    jsr end_screen_set_OAM
    jsr end_screen_set_scroll
    jsr end_screen_set_background
    jsr end_screen_draw_text

    ; store that the end screen has been drawn
    lda game_info ; load game_info into A
    and #%11101111 ; set e to 0
    sta game_info ; store changes into game_info

    rts
.endproc


.proc end_screen_set_OAM
    ldx #0 ; loop counter
    lda #$FF ; The value to put the sprites away to

loop:
    sta oam, x ; The first byte of a sprite is always Y, so we make it #$FF

    inx ; Increment 4 times to get the next Y
    inx
    inx
    inx
    cpx #0 ; If its back to 0, it means we looped over them all
    beq end
        jmp loop ; Continue loop

end:
    rts
.endproc

.proc end_screen_set_scroll
    ;Sets 0 in both scroll values
    lda #0
    sta scroll_x
    sta scroll_y

    ;sets the current nametable to the topleft one
    lda ppu_control_copy
    and #%01111100
    sta PPU_CONTROL
    sta ppu_control_copy

    rts
.endproc

.proc end_screen_set_background
    ; TODO: set background for the end screen

    ; Draws the start screen tiles ; now also for nt2
    ; IMPORTANT TO THIS CODE IS THAT WHEN YOU WRITE TO PPU_DATA IT AUTO INCREMENTS ITS ADRESS SO PERFECT FOR HERE!!!!
    ; Update: will now also set background for nt2
    lda #0 ; 0 being nt1
nametable_select:
    pha ; for comparing later and to switch to second nt
    ;Sets up the start position of where to draw
    ldx PPU_STATUS ;Resets the write toggle
    cmp #0
    beq :+
        ldx #>PPU_NAMETABLE_TWO_START
        jmp :++
    :
        ldx #>PPU_NAMETABLE_ONE_START ;Puts the hb of the first nametable in ppu adress
    :
    stx PPU_ADDRESS
    cmp #0
    beq :+
        ldx #<PPU_NAMETABLE_TWO_START
        jmp :++
    :
        ldx #<PPU_NAMETABLE_ONE_START ;Puts the hb of the first nametable in ppu adress
    :
    stx PPU_ADDRESS
    lda #START_SCREEN_TILE ;Put in a the tile which we will use to draw the background

    ldy #0 ;Will keep count of the Y tiles

;A nested for loop which goes over all the tiles in the background
loop_y:
    iny

    cpy #NAMETABLE_Y_TILES + 1 ;+1 because we start counting with an imdediate increment.
    beq end
        ldx #0 ;Will keep count of the x tiles

loop_x:
    inx

    cpx #NAMETABLE_X_TILES + 1 ;+1 because we start counting with an imdediate increment.
    beq loop_y
        sta PPU_DATA ;Draw the tile on the screen
        jmp loop_x

end:
    pla
    clc ; clearing before addition
    adc #1 ; incrementing A
    cmp #1
    beq nametable_select
    rts
.endproc


.proc end_screen_draw_text
    ; constants
    GAME_OVER_TEXT_POSITION_HB = $20
    GAME_OVER_TEXT_POSITION_LB = $EB
    SCORE_TEXT_POSITION_HB = $21
    SCORE_TEXT_POSITION_LB = $47
    RESTART_TEXT_POSITION_HB = $22
    RESTART_TEXT_POSITION_LB = $2A

    ; draw "game over!" text
    lda #$FF
    pha
    ldx #10
    :
        dex
        lda game_over_text, x
        pha
        cpx #0
        bne :-
    lda #GAME_OVER_TEXT_POSITION_LB
    pha
    lda #GAME_OVER_TEXT_POSITION_HB
    pha
    jsr draw_tile_text

    ; draw "your score: xxxxx" text
    lda #TILE_NUMBERS_START
    sta temp_zp_byte0
    jsr get_score_digits
    ldx #13
    :
        dex
        lda your_score_text, x
        pha
        cpx #0
        bne :-
    lda #SCORE_TEXT_POSITION_LB
    pha
    lda #SCORE_TEXT_POSITION_HB
    pha
    jsr draw_tile_text

    ; draw "press A to restart text"
    lda #$FF
    pha
    ldx #PRESS_START_TEXT_LENGTH
    :
        dex
        lda press_start_text, x
        pha
        cpx #0
        bne :-
    lda #RESTART_TEXT_POSITION_LB
    pha
    lda #RESTART_TEXT_POSITION_HB
    pha
    jsr draw_tile_text

    rts
.endproc



; HOW TO USE!
; 0. Push $FF - this is terminating character
; 1. Push all letters onto the stack in reverse order
; 2. Push the low byte of the text's position onto the stack
; 3. Push the high byte of the text's position onto the stack
; Example code:
;     lda #$FF ; load $FF (terminating character) into A
;     pha ; push it onto the stack
;     ldx #<LENGTH OF THE TEXT> ; load the length of the stack into X
;     :
;         dex ; decrement X
;         lda <TEXT ADDRESS>, x ; get the character with index X
;         pha ; push it onto the stack
;         cpx #0 ; compare X with 0
;         bne :- ; if X != 0, repeat the loop
;     lda #<TEXT POSITION LB> ; load the low byte of the text position
;     pha ; push it onto the stack
;     lda #<TEXT POSITION HB> ; load the high byte of the text position
;     pha ; push it onto the stack
;     jsr draw_tile_text ; call draw_tile_text
.proc draw_tile_text
    ; pull the return address and store it into 2 bytes of return_address
	pla
	sta return_address
	pla
	sta return_address + 1

    lda PPU_STATUS ; reset the write toggle

    pla ; pull hb from stack into A
    sta PPU_ADDRESS ; store hb into PPU_ADDRESS
    sta temp_zp_byte2 ; store hb into temp_zp_byte2

    pla ; pull lb from stack into A
    sta PPU_ADDRESS ; store lb into PPU_ADDRESS
    tay ; transfer value from A to Y

    ldx #0 ; character idx
loop:
    pla ; pull the character from stack into A
    cmp #' ' ; compare with space character
    bne draw_letter ; if it's not the space character, branch to drawing it
        inx ; increment the current character index
        lda PPU_STATUS ; reset the write toggle

        lda temp_zp_byte2 ; load hb from temp_zp_byte2
        sta PPU_ADDRESS ; store temp_zp_byte2 into PPU_ADDRESS

        tya ; transfer the lb into A
        clc ; clear carry
        adc #1 ; add 1 because we ant to skip the current adress
        sta PPU_ADDRESS ; store lb into PPU_ADDRESS
        tay ; store the new lb address

        jmp loop ;continue loop

draw_letter:
    cmp #$FF ; compare the letter with terminating character $FF
    beq end ; if it is the terminating character, branch to end the text drawing

    sta PPU_DATA ; store the letter in ppu data, this corresponds to a tile defined in character rom
    inx ; increment the character idx in X
    iny ; increment the current lb address in Y

    jmp loop

end:
    ; push the return address back on stack
	lda return_address + 1
	pha
	lda return_address
	pha
    rts
.endproc