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

    ;Tells the game to redraw everything
    lda #2
    sta nmi_ready

    rts

.endproc


.proc start_gameplay_loop_player_input
    ;Based on player input go to the gameplay loop

    lda input_buffers ;Loads the input
    and #PAD_START  ;Makes it so only the start button remains
    cmp #PAD_START  ;Checks whether the start button is pressed
    bne end ;If the button was not pressed dont do thins
    	jsr start_gameplay_loop ;If button was pressed, go to gameplay loop

end:
    
    rts

.endproc

.proc start_start_screen_player_input
    ;Based on player input go to the start screen

    lda input_buffers ;Loads the input
    and #PAD_B  ;Makes it so only the B button remains
    cmp #PAD_B  ;Checks whether the B button is pressed
    bne end ;If the button was not pressed dont do thins
    	jsr activate_start_screen ;If button was pressed, go to gameplay loop

end:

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
    jsr start_screen_draw_press_a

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
    inx
    inx
    inx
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


.proc start_screen_draw_press_a
    lda #$FF ; load $FF (terminating character) into A
    pha ; push it onto the stack
    ldx #PRESS_START_TEXT_LENGTH ; load the length of the stack into X
    :
        dex ; decrement X
        lda press_start_text, x ; get the character with index X
        pha ; push it onto the stack
        cpx #0 ; compare X with 0
        bne :- ; if X != 0, repeat the loop
    lda #TEXT_START_SCREEN_POSITION_LB ; load the low byte of the text position
    pha ; push it onto the stack
    lda #TEXT_START_SCREEN_POSITION_HB ; load the high byte of the text position
    pha ; push it onto the stack
    jsr draw_tile_text ; call draw_tile_text

    rts

.endproc

; .proc start_screen_draw_press_a
; ;DRAWS Press a to start

; lda PPU_STATUS ;Reset the toggle write
; lda #TEXT_START_SCREEN_POSITION_HB ;Load the hb of the wanted position where we want to draw the text
; sta PPU_ADDRESS ;Store the aress
; lda #TEXT_START_SCREEN_POSITION_LB ;Load the lb of the wanted position where we want to draw the text
; sta PPU_ADDRESS ;Store the adress

; ldx #0 ;loop idx
; ldy #TEXT_START_SCREEN_POSITION_LB ;Keeps track of the current lb adress where we are drawing the text

; loop:
; lda start_screen_text,x ;Gets the current letter defined in rom data
; cmp #0 ;Compare if the value is 0, in other words space
; bne not_0_letter ;If it is not 0, draw the letter
;     ;THE WHOLE GOAL OF THIS: is to skip drawing a letter when we need a space. This is this code for that. Important to understand!
;     inx ;Increment the current letter
;     lda PPU_STATUS ;Reset the toggle write
;     lda #TEXT_START_SCREEN_POSITION_HB ;Load the hb into ppu adress
;     sta PPU_ADDRESS ;store the aress

;     tya ;Transfer the lb we are following of the adress into a
;     clc ;Clear carry
;     adc #1 ;Add 1 because we ant to skip the current adress

;     sta PPU_ADDRESS ;Store lb into the adress
;     iny ;increment the current lb adress

;     jmp loop ;continue loop

; not_0_letter:
; sta PPU_DATA ;store the letter in ppu data, this corresponds to a tile defined in character rom
; inx ;Increment the loop idx
; iny ;Increment the current lb adress
; cpx #TEXT_START_SCREEN_AMOUNT ;Check if X is the size of the text we want to draw
; bne loop ;Loop if it isnt equal

; rts

; .endproc