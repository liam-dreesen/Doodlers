;*****************************************************************
; Functions
;*****************************************************************

.proc activate_start_screen
;Functions is called when dying or at the start to set the start screen

lda #1 ;puts true into A
sta is_at_start_screen ;Tells the game we are at the start screen
sta needs_to_draw_start_screen ;Tells the game we need to draw the start screen

rts
.endproc


.proc deactivate_start_screen
;Function is called when starting the gameplay loop

rts
.endproc


.proc draw_start_screen
;Draws the start screen background

jsr start_screen_set_palettes
jsr start_screen_set_background
jsr start_screen_set_scroll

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
and #%0000011
lda PPU_CONTROL
lda ppu_control_copy

rts
.endproc

.proc start_screen_set_palettes
;Sets the start screen palettes

rts
.endproc


.proc start_screen_set_background
;Draws the start screen tiles
;IMPORTANT TO THIS CODE IS THAT WHEN YOU WRITE TO PPU_DATA IT AUTO INCREMENTS ITS ADRESS SO PERFECT FOR HERE!!!!

;Sets up the start position of where to draw
lda PPU_STATUS ;Resets the write toggle
lda #$20 ;Puts the hb of the first nametable in ppu adress
sta PPU_ADDRESS
lda #$00 ;Puts the lb of the first nametable in ppu adress
sta PPU_ADDRESS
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
rts
.endproc