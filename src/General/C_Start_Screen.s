;*****************************************************************
; Functions
;*****************************************************************

.proc activate_start_screen
    ;Functions is called when dying or at the start to set the start screen

    ; lda #1 ;puts true into A
    ; sta is_at_start_screen ;Tells the game we are at the start screen
    ; sta needs_to_draw_start_screen ;Tells the game we need to draw the start screen
    lda game_info ; load game_info into A
    ora #%11000000 ; set S and s to 1
    sta game_info ; store changes into game_info


    ; music and sound handling
    ; clear sound channels
    ldx #SOUND_CHANNEL0
    jsr famistudio_sfx_clear_channel
    ldx #SOUND_CHANNEL1
    jsr famistudio_sfx_clear_channel
    ldx #SOUND_CHANNEL2
    jsr famistudio_sfx_clear_channel
    ldx #SOUND_CHANNEL3
    jsr famistudio_sfx_clear_channel

    jsr famistudio_music_stop
    
    lda game_info
    and #%00001000
    cmp #%00001000
    beq :+
        lda #MAIN_MENU_MUSIC_INDEX
        jsr play_music
    :

    
    ; info needed for the selection of the buttons
    lda #0          ; reset the select_info byte to 00000000
	sta select_info ; "  "
	lda #3 ; sets the amount of buttons to 3
	sta selection_buttons_amount ; "  "
    ; sets every selection buttons arrow position (where the arrow has to go of button 1, 2, ...)
	lda #START_SCREEN_BUTTONS_POS_ROW_2_HB
	sta selection_buttons_positions
	lda #START_SCREEN_BUTTONS_POS_ROW_2_LB
	sta selection_buttons_positions + 1
	lda #START_SCREEN_BUTTONS_POS_ROW_4_HB
	sta selection_buttons_positions + 2
	lda #START_SCREEN_BUTTONS_POS_ROW_4_LB
	sta selection_buttons_positions + 3
    lda #START_SCREEN_BUTTONS_POS_ROW_6_HB
	sta selection_buttons_positions + 4
	lda #START_SCREEN_BUTTONS_POS_ROW_6_LB
	sta selection_buttons_positions + 5

    ;Tells the game to redraw everything
    lda #2
    sta nmi_ready

    rts

.endproc

.proc update_start_screen
    
    jsr update_random_seed_start_screen ;Updates the random seed based on the frames
	jsr start_screen_input ; all the input handling for the start screen

    rts

.endproc

;; all input of the start screen
.proc start_screen_input

    ldx selection_buttons_amount ; amount of button that can be selected
    dex ; decreased for logic
    stx temp_zp_byte0 ; stores it in temp to compare with X

    lda select_info ; loads the select info
    and #%00000111 ; and it to only get the current selected button on screen
; PAD DOWN
    lda old_input_buffers ; load the old input buffer to see if its the first frame that this button is pressed 
    eor #$FF ; xor every bit to inverse for logic
    and input_buffers ; and it with with the current input, now everything that was not pressed previeous frame and now is pressed is 1
    and #PAD_DOWN  ;Makes it so only the correct button remains
    cmp #PAD_DOWN  ;Checks whether the correct button is pressed
    bne check2 ; skips over this to next button
        ;jsr start_gameplay_loop
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp temp_zp_byte0 ; compares it to the last button index
        beq check2 ; branches if already on last button
            inc select_info ; increase what button we are on
            lda select_info ; switches the S bit on meaning switched slection
            ora #%00001000  ; "  "
            sta select_info ; "  "
            
            lda #BUTTON_CHANGE_SOUND_INDEX
            ldx #SOUND_CHANNEL0
            jsr play_sfx

            lda #2        ; tells nmi it needs to redraw sum
	        sta nmi_ready ; "  "
check2: ; PAD UP
    lda old_input_buffers ; load the old input buffer to see if its the first frame that this button is pressed 
    eor #$FF ; xor every bit to inverse for logic
    and input_buffers ; and it with with the current input, now everything that was not pressed previeous frame and now is pressed is 1
    and #PAD_UP  ;Makes it so only the correct button remains
    cmp #PAD_UP  ;Checks whether the correct button is pressed
    bne check3 ; skips over this to next button
        ;jsr start_gameplay_loop
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp #0 ; compares it to the first button index
        beq check3 ; branches if already on first button
            dec select_info ; decrease what button we are on
            lda select_info ; switches the S bit on meaning switched slection
            ora #%00001000  ; "  "
            sta select_info ; "  "

            lda #BUTTON_CHANGE_SOUND_INDEX
            ldx #SOUND_CHANNEL0
            jsr play_sfx

            lda #2        ; tells nmi it needs to redraw sum ; ASK - should i put this to 1 instead if 2 bc its not that heavy?
	        sta nmi_ready ; "  "
check3: ; PAD START 
    lda old_input_buffers ; load the old input buffer to see if its the first frame that this button is pressed 
    eor #$FF ; xor every bit to inverse for logic
    and input_buffers ; and it with with the current input, now everything that was not pressed previeous frame and now is pressed is 1
    and #PAD_START  ;Makes it so only the correct button remains
    cmp #PAD_START  ;Checks whether the correct button is pressed
    bne check4 ; skips over this to next button
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp #0 ; check if you are on single player
        bne :+ ; branches if not
            lda game_info ; loads game info
            and #%11111011 ; sets T bit (two player bit) to 0
            sta game_info ; stores updated info
            jmp start_loop
        :
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp #1 ; check if you are on multiplayer
        bne :+ ; branches if not
            lda game_info ; loads game info
            ora #%00000100 ; sets T bit (two player bit) to 1
            sta game_info ; stores updated info
            jmp start_loop
        :
        lda select_info ; loads the select info
        and #%00000111 ; and it to only get the current selected button on screen
        cmp #2 ; check if you are on multiplayer
        bne :+ ; branches if not
            lda game_info ; loads game info
            eor #%00001000 ; toggles M bit (mute bit)
            sta game_info ; stores updated info
            lda select_info ; loads game info
            ora #%00010000 ; sets M bit (mute screen toggle bit) to 1
            sta select_info ; stores updated info
            lda #2        ; tells nmi it needs to redraw sum ; ASK - should i put this to 1 instead if 2 bc its not that heavy?
	        sta nmi_ready ; "  "
        :
        jmp check4
    start_loop:
        lda #BUTTON_PRESS_SOUND_INDEX
        ldx #SOUND_CHANNEL3
        jsr play_sfx

        jsr start_gameplay_loop
check4:
    
    rts

.endproc

; ASK - delete this whole this, i assume debug purpose

.proc check_activate_start_screen
    ;Based on player input go to the start screen

    lda input_buffers ;Loads the input
    and #PAD_B  ;Makes it so only the B button remains
    cmp #PAD_B  ;Checks whether the B button is pressed
    bne end ;If the button was not pressed dont do this
    	jsr activate_start_screen ;If button was pressed, go to start screen

end:

    rts

.endproc

;*****************************************************************
; V-blank Functions
;*****************************************************************

; this function resets all the position in the array selection_buttons_positions and then puts an arrow by the selected on from select_info
; To make selection system you basically need to, at the start of the selection screen, say were the start of all selection options are,
; and how many buttons there are in the scene.
; This function will use all that to reload the selection and show the correct selected.
; you have to call this function urself in Vblank if you made a selection change
; use the bit in select_info in your mainloop functions and then in Vblank check for that bit, dont forget to turn it back off aswell
.proc reload_selection

    asl selection_buttons_amount ; does x2 bc each have a high and low byte meaning twice at many bytes then buttons
    ldx #0 ; loads 0 in X as start

loop:
    
    lda PPU_STATUS ; reset the write toggle
    lda selection_buttons_positions ; gets the hb
    sta PPU_ADDRESS ; store hb into PPU_ADDRESS
    inx ; inceases X to get lb
    lda selection_buttons_positions, X ; gets the lb
    sta PPU_ADDRESS ; store lb into PPU_ADDRESS

    lda #$72 ; load the left side |
    sta PPU_DATA ; stores it into ppu data

    inx ; inc X
    cpx selection_buttons_amount ; checks if we are at the end
    bne loop ; if not loop again 

    lda select_info ; load select info to load the right arrow in
    and #%00000111 ; to get the position
    asl ; do times 2 bc hb and lb, total takes 2 bytes
    tax ; transfers it to x to do offset

    lda PPU_STATUS ; reset the write toggle
    lda selection_buttons_positions, X ; gets the hb
    sta PPU_ADDRESS ; store hb into PPU_ADDRESS
    inx ; inceases X to get lb
    lda selection_buttons_positions, X ; gets the lb
    sta PPU_ADDRESS ; store lb into PPU_ADDRESS

    lda #$81 ; load the >|
    sta PPU_DATA ; stores it into ppu_data

    lsr selection_buttons_amount

    lda select_info ; turn off the S bit
	and #%11110111  ; "  "
	sta select_info ; "  "

    rts

.endproc

; this functions check if muted or not and based on that its gonna draw mute or unmute
.proc reload_mute_button

    lda game_info
    and #%00001000
    cmp #%00001000
    beq :+
        lda #MAIN_MENU_MUSIC_INDEX
        jsr play_music
        jmp :++
    :
        jsr famistudio_music_stop
    :

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_6_LENGTH ; load the length of the stack into X
:
    dex ; decrement X
    lda game_info ; loads in game_info to see if its muted or not
    and #%00001000 ; "  "
    cmp #%00001000 ; "  "
    beq :+ ; goes to draw unmute if we are muted
    lda start_screen_butons_row_6_mute, x ; get the character with index X
    jmp :++ ; skips unmute button
    :
    lda start_screen_butons_row_6_unmute, x ; get the character with index X
    :
    pha ; push it onto the stack
    cpx #0 ; compare X with 0
    bne :--- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_6_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_6_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    lda select_info ; turn off the M bit
	and #%11101111  ; "  "
	sta select_info ; "  "

    jsr reload_selection ; calls this again bc the whole row is being redrawn including the selection arrow

    rts

.endproc

.proc draw_start_screen
    ;Draws the start screen background

    ;Resets ALL ppu stuff look at method to see specifics!
    jsr start_screen_set_palettes
    jsr start_screen_set_background
    jsr start_screen_set_scroll
    jsr start_screen_set_OAM
    jsr start_screen_draw_name
    jsr start_screen_draw_buttons

    ;Tells the game that we have drawn the screen, so it doesnt happen again

       lda game_info ; load game_info into A
       and #%10111111 ; set s to 0
       sta game_info ; store changes into game_info
    ; lda #0
    ; sta needs_to_draw_start_screen

    rts
    
.endproc

.proc start_screen_set_scroll
    ;Resets the scroll and current nametable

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

.proc start_screen_set_OAM
    ;Put all the sprites away so we dont see them anymore

    ldx #0 ;Our loop counter
    lda #$FF ;The value to put the sprites away

loop:
    sta oam, x ;The first byte of a sprite is always Y, pu that to #$FF
    inx ;Increment 4 times to get the next Y
    inx ; "  "
    inx ; "  "
    inx ; "  "
    cpx #0 ;If its back to 0, it means we looped over them alls
    beq end 
        jmp loop ;Continue loop

end:
    rts

.endproc

.proc start_screen_set_palettes
    ;Sets the start screen palettes
    ;IMPORTANT TO THIS CODE IS THAT WHEN YOU WRITE TO PPU_DATA IT AUTO INCREMENTS ITS ADRESS SO PERFECT FOR HERE!!!!
    ldx #0 ; will decide on what nt to use

nt_loop:
    lda PPU_STATUS ;Resets the write toggle
    cpx #0
    beq :+
        lda #NAMETABLE_2_ATRIBUTE_hb
        jmp :++
:
        lda #NAMETABLE_1_ATRIBUTE_hb ;Puts the hb of the first attribute table in ppu adress
:
    sta PPU_ADDRESS
    cpx #0
    beq :+
        lda #NAMETABLE_2_ATRIBUTE_lb
        jmp :++
:
        lda #NAMETABLE_1_ATRIBUTE_lb ;Puts the hb of the first attribute table in ppu adress
:
    sta PPU_ADDRESS

    lda #BASIC_PALETTE_WHITE ; 2 bits per tile-> 2x2

    ldy #0 ;set 0 for the loop

loop:
        sta PPU_DATA ;store our pallete in the attribute table
        iny ;increment loop
        cpy #ATRIBUTE_TABLE_AMOUNT ;checks if it went over all palettes
        bne loop ;If idx is the same as the table amount stop.

    inx
    cpx #2
    bne nt_loop

    rts

.endproc


.proc start_screen_set_background
    ; Draws the start screen tiles ; now also for nt2
    ; IMPORTANT TO THIS CODE IS THAT WHEN YOU WRITE TO PPU_DATA IT AUTO INCREMENTS ITS ADRESS SO PERFECT FOR HERE!!!!
    ; update: will now also set background for nt2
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

.proc start_screen_draw_name
    ;Draws NESJUMP at the start screen

first_loop_setup: ;Sets up the first horizontal draw of NESJUMP
    lda PPU_STATUS ;Resets the write toggle
    lda #NAME_START_SCREEN_GAME_POSITION_HB ;Load the hb of the wanted position where we want to draw NESjump
    sta PPU_ADDRESS ;Store in ppu adress
    lda #NAME_START_SCREEN_GAME_POSITION_LB ;Load the lb of the wanted position where we want to draw NESjump
    sta PPU_ADDRESS ;Store in ppu adress

    ldx #0 ;Loop idx
    lda #NAME_START_SCREEN_GAME_START_TILE ;The amount of wanted tiles we horizontally want to draw

first_loop:
    sta PPU_DATA ;Draw the tile to our screen
    clc ;Clear carry
    adc #1 ;Add 1 to A which holds our tile -> tiles are setup so you just need to increment a for the right tile.

    inx ;Increase loop idx
    cpx #NAME_START_SCREEN_GAME_HORIZONTAL_LENGTH ;Checks if we have the horizontal length we want
    beq second_loop_setup ;Keep looping if we do not yet have the length of the horizontal draw
        jmp first_loop


second_loop_setup:
    lda PPU_STATUS ;Resets the write toggle
    lda #NAME_START_SCREEN_GAME_POSITION_HB ;Load the hb of the wanted position where we want to draw NESjump
    sta PPU_ADDRESS ;Store in ppu adress
    lda #(NAME_START_SCREEN_GAME_POSITION_LB + $20)  ;Load the hb of the wanted position where we want to draw NESjump, +32 because we want it beneath the other letters
    sta PPU_ADDRESS ;Store in ppu adress

    ldx #0 ;Loop idx
    lda #(NAME_START_SCREEN_GAME_START_TILE + NAME_START_SCREEN_GAME_HORIZONTAL_LENGTH)  ;The amount of wanted tiles we horizontally want to draw
    ;we add 8 because we want to keep drawing from where we left off

second_loop:
    sta PPU_DATA ;Draw the tile to our screen
    clc ;Clear carry
    adc #1 ;Add 1 to A which holds our tile -> tiles are setup so you just need to increment a for the right tile.

    inx ;Increase loop idx
    cpx #NAME_START_SCREEN_GAME_HORIZONTAL_LENGTH ;Checks if we have the horizontal length we want
    beq end ;Keep looping if we do not yet have the length of the horizontal draw
        jmp second_loop

end:
    rts

.endproc

.proc start_screen_draw_buttons

; ROW 1

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_1_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda start_screen_butons_row_1, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_1_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_1_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

; ROW 2

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_2_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda start_screen_butons_row_2, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_2_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_2_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 3

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_3_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda start_screen_butons_row_3, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_3_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_3_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 4

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_4_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda start_screen_butons_row_4, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_4_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_4_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 5

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_5_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda start_screen_butons_row_5, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_5_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_5_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 6

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_6_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda game_info ; loads game_info into A to check if muted or not
        and #%00001000 ; masks M bit (muted bit)
        cmp #%00001000 ; "  "
        beq :+ ; skips mto draw unmute if its muted
        lda start_screen_butons_row_6_mute, x ; get the character with index X
        jmp :++ ; skips unmute button
        :
        lda start_screen_butons_row_6_unmute, x ; get the character with index X
        :
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :--- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_6_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_6_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    ; ROW 7

    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack

    ldx #START_SCREEN_BUTTONS_ROW_7_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda start_screen_butons_row_7, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop

    lda #START_SCREEN_BUTTONS_POS_ROW_7_LB ; load the high byte of the text position
    pha ; push it onto the stack
    lda #START_SCREEN_BUTTONS_POS_ROW_7_HB ; load the low byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    rts

.endproc