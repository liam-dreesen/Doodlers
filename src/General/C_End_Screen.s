;*****************************************************************
; Functions
;*****************************************************************

; Call this function to end the game
.proc end_game
    ; jsr init_apu
    jsr famistudio_music_stop
    
    lda #PLAYER_DEATH_SOUND_INDEX
    ldx #SOUND_CHANNEL0
    jsr play_sfx

    ;put player on top of the screen
    lda #0
    sta players_y

    lda #4
    sta players_velocity

    lda game_info ; load game_info into A
    ora #%00110000 ; set E and e to 1
    sta game_info ; store changes into game_info

    lda refresh_platform_param ; in case platform row set for refreshing in game loop -> set byte B of -BNXXXXX to not refresh (V-blanc function will ignore refreshing of row)
    and #%00111111
    sta refresh_platform_param

    ; resets the select_info to 00000000 aka position 0 and no change made
    lda #0
	sta select_info
	lda #2
    ; info needed for the selection of the buttons
	sta selection_buttons_amount
	lda #END_SCREEN_BUTTONS_POS_ROW_2_HB
	sta selection_buttons_positions
	lda #END_SCREEN_BUTTONS_POS_ROW_2_LB
	sta selection_buttons_positions + 1
	lda #END_SCREEN_BUTTONS_POS_ROW_4_HB
	sta selection_buttons_positions + 2
	lda #END_SCREEN_BUTTONS_POS_ROW_4_LB
	sta selection_buttons_positions + 3

    jsr save_highscore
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
;    lda input_buffers ; load the input into A
;    and #PAD_START ; apply PAD_A as a mask
;    cmp #PAD_START ; compare it to PAD_A
;    bne :+ ; if it's not equal, A wasn't pressed
;        ; else A is pressed
;        lda game_info ; load game_info into A
;        and #%11001111 ; set E and e to 0
;        sta game_info ; store changes into game_info
;
;        jsr start_gameplay_loop ;If button was pressed, go to gameplay loop
;    :
    jsr end_screen_input

    lda game_info ;Load the game info
    and #%00000100 ;Check whether 2 player is on or off
    cmp #%00000100
    beq end ;If it is on, do not update the player 1 velocity
        lda players_y ; load player_y into A
        cmp #240 ; compare top 240 (y value to hide the sprite)
        beq :++ ; if it equals to 240, skip this part
            ; otherwise player falls down
            lda players_y ; load player_y into A
            clc ; clear carry
            adc players_velocity ; add the player velocity
            bcc :+ ; if player_y has overflown, put it to hiding value of 240
                lda #240 ; load 240 into A
                ; sta player_y ; store it into player_y
            :
            sta players_y  ; store changes into player_y

            jsr update_player_sprite ; update the player sprite
    :

end:
    rts
.endproc

;; all input of the end screen
.proc end_screen_input

    ldx selection_buttons_amount ; index of last button aka amount of buttons minus 1
    dex
    stx temp_zp_byte0 ; stores it in temp to compare with X

    lda select_info ; loads the select info
    and #%00000111 ; and it to only get the current selected button on screen
; PAD DOWN
    lda old_input_buffers ; load the old input buffer to see if its the first frame that this button is pressed 
    eor #$FF ; xor every bit to inverse for logic
    and input_buffers ; and it with with the current input, now everything that was not pressed previeous frame and now is pressed is 1
    and #PAD_DOWN  ;Makes it so only the correct button remains
    cmp #PAD_DOWN  ;Checks whether the correct button is pressed
    bne :+ ; skips over this to next button
        ;jsr start_gameplay_loop
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp temp_zp_byte0 ; compares it to the last button index
        beq :+ ; branches if already on last button
            inc select_info ; increase what button we are on
            lda select_info ; switches the S bit on meaning switched slection
            ora #%00001000  ; "  "
            sta select_info ; "  "
            lda #2        ; tells nmi it needs to redraw sum
	        sta nmi_ready ; "  "
: ; PAD UP
    lda old_input_buffers ; load the old input buffer to see if its the first frame that this button is pressed 
    eor #$FF ; xor every bit to inverse for logic
    and input_buffers ; and it with with the current input, now everything that was not pressed previeous frame and now is pressed is 1
    and #PAD_UP  ;Makes it so only the correct button remains
    cmp #PAD_UP  ;Checks whether the correct button is pressed
    bne :+ ; skips over this to next button
        ;jsr start_gameplay_loop
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp #0 ; compares it to the first button index
        beq :+ ; branches if already on first button
            dec select_info ; decrease what button we are on
            lda select_info ; switches the S bit on meaning switched slection
            ora #%00001000  ; "  "
            sta select_info ; "  "
            lda #2        ; tells nmi it needs to redraw sum
	        sta nmi_ready ; "  "
: ; PAD START 
    lda old_input_buffers ; load the old input buffer to see if its the first frame that this button is pressed 
    eor #$FF ; xor every bit to inverse for logic
    and input_buffers ; and it with with the current input, now everything that was not pressed previeous frame and now is pressed is 1
    and #PAD_START  ;Makes it so only the correct button remains
    cmp #PAD_START  ;Checks whether the correct button is pressed
    bne :+++ ; skips over this to next button
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp #0 ; check if you are on button 1 or 2
        bne :+ ; branches if on button 2
            jsr start_gameplay_loop
            jmp :++
        :
            jsr activate_start_screen
        :
:
    
    rts

.endproc

;*****************************************************************
; V-blank Functions
;*****************************************************************

.proc draw_end_screen
    jsr end_screen_set_OAM
    jsr end_screen_set_scroll
    jsr end_screen_set_background
    jsr end_screen_draw_text

    lda game_info ;Load the game info
    and #%00000100 ;Check whether 2 player is on or off
    cmp #%00000100
    beq draw_2_player_end_screen ;If on, draw stuff only for 2 player game mode.
        jmp draw_1_player_end_screen ;If on, draw stuff only for 1 player game mode.

draw_1_player_end_screen:
    jsr draw_highscore
    jmp end

draw_2_player_end_screen:
    jsr draw_which_player_won_text
    jsr draw_which_player_won_sprite
    jmp end

end:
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
    RESTART_TEXT_POSITION_HB = $21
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

    lda score ;Load the score
	sta score_digits_base_10 ;Store it to get digits of base 10
	lda score + 1 ;Load the score
	sta score_digits_base_10 + 1 ;Store it to get digits of base 10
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

    ; draws the selection menu

    ; ROW 1
    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #END_SCREEN_BUTTONS_ROW_1_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda end_screen_butons_row_1, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #END_SCREEN_BUTTONS_POS_ROW_1_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #END_SCREEN_BUTTONS_POS_ROW_1_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 2
    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #END_SCREEN_BUTTONS_ROW_2_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda end_screen_butons_row_2, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #END_SCREEN_BUTTONS_POS_ROW_2_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #END_SCREEN_BUTTONS_POS_ROW_2_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 3
    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #END_SCREEN_BUTTONS_ROW_3_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda end_screen_butons_row_3, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #END_SCREEN_BUTTONS_POS_ROW_3_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #END_SCREEN_BUTTONS_POS_ROW_3_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 4
    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #END_SCREEN_BUTTONS_ROW_4_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda end_screen_butons_row_4, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #END_SCREEN_BUTTONS_POS_ROW_4_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #END_SCREEN_BUTTONS_POS_ROW_4_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 5
    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #END_SCREEN_BUTTONS_ROW_5_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda end_screen_butons_row_5, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #END_SCREEN_BUTTONS_POS_ROW_5_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #END_SCREEN_BUTTONS_POS_ROW_5_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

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

.proc draw_which_player_won_text
;Draw the PLAYER 1 WON! player text

;Load and push terminator
lda #$FF ;Load terminator
pha ;Push

ldx #PLAYER_WON_TEXT_LENGTH ;Load text length

loop:
    dex ;Decrement x
    lda died_player ;Load into a chich player died
    cmp #0 ;If 0, that means player 1 died so player 2 won
    beq player_2_won ;If player 1 died go to player 2
        lda player_1_won_text, x ;Load player 1 text
        jmp continue_loop ;Continue loop

player_2_won:
    lda player_2_won_text, x ;Load player 2 text
    jmp continue_loop ;Continue loop
    
continue_loop:
    pha ;Push A
    cpx #0 ;Check if we went over all the letters
    bne loop ;If not, continue loop
        lda #PLAYER_WON_TEXT_LB ;If we did, push the lb position on stack
        pha
        lda #PLAYER_WON_TEXT_HB ;push the hb position on stack
        pha
        jsr draw_tile_text ;Draw text

rts
.endproc

.proc draw_which_player_won_sprite
;Draw the player who won next to the text

lda #0 ;Load into A 0

ldx died_player ;Load into x which player died
cpx #0 ;Check whether it is 0
bne draw ;Is it 0, no offset needs to be given
    lda #16 ;Add an offset for which sprites we need to acces
    jmp draw ;Draw

draw:
tay ;Transfer the sprite offset to y

;Explain once, the same for all of them just a different sprite of the character.
lda #(PLAYER_WON_SPRITE_Y + 0) ;Load the topleft y sprite position in the screen
sta oam + (8 * 4) + 0, y ;Store it in the sprites y
lda #(PLAYER_WON_SPRITE_X + 0) ;Load the topleft x sprite position in the screen
sta oam + (8 * 4) + 3, y ;Store it in the sprites x

;Here an offset is added to the x, because its 2x2
lda #(PLAYER_WON_SPRITE_Y + 0)
sta oam + (9 * 4) + 0, y
lda #(PLAYER_WON_SPRITE_X + 8)
sta oam + (9 * 4) + 3, y

;Here an offset is added to the y, because its 2x2
lda #(PLAYER_WON_SPRITE_Y + 8)
sta oam + (10 * 4) + 0, y
lda #(PLAYER_WON_SPRITE_X + 0)
sta oam + (10 * 4) + 3, y

;Here an offset is added to the x and y, because its 2x2
lda #(PLAYER_WON_SPRITE_Y + 8)
sta oam + (11 * 4) + 0, y
lda #(PLAYER_WON_SPRITE_X + 8)
sta oam + (11 * 4) + 3, y

rts
.endproc