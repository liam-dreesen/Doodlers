;*****************************************************************
; Vblank Functions
;*****************************************************************

.proc heavy_rendering

    lda #%00000000
	sta PPU_MASK ; turns off rendering for ppu

	lda ppu_control_copy
	and #%01111111    ;first bit sets nmi interrupts on or off, need to be off for heavy rendering
	sta PPU_CONTROL
	
; check if on start screen
	lda game_info ; load game_info into A
	asl ; shift left to get S into the carry
	bcc end_screen_check
		asl ; shift left to get s into the carry
		bcc :+
			jsr setup_palette
			jsr draw_start_screen
		:
		lda select_info ; load select_info into A
		and #%00001000 ; get the S bit meaning Switch happened
		cmp #%00001000
		bne :+ ; branch if not the case
			jsr reload_selection ; reload function
		:
        lda select_info ; load select_info into A
		and #%00010000 ; get the M bit meaning switch mute happened
		cmp #%00010000
		bne :+ ; branch if not the case
			jsr reload_mute_button ; reload function
		:
		jmp enable ; skips gameplay loop

end_screen_check:
; check if on end screen
	lda game_info ; load game_info into A
	asl ; shift left to get S into the carry
	asl ; shift left to get s into the carry
	asl ; shift left to get E into the carry
	bcc gameplay_loop
        asl ; shift left to get e into the carry
	    bcc :+ ; if e is 0, skip to next :
		    ; else draw the end screen
		    jsr draw_end_screen
	    :
		lda select_info ; load select_info into A
		and #%00001000 ; get the S bit meaning Switch happened
		cmp #%00001000
		bne :+ ; branch if not the case
			jsr reload_selection ; reload function
		:
		jmp enable ; skips gameplay loop

gameplay_loop: ;GAMEPLAY LOOP, put code here
	
	jsr clear_background	
	lda #0 ; A is argument for draw_platform_nametables (0 ? nt1 : nt2)
	jsr draw_platform_nametables
	lda #1 ; A is argument for draw_platform_nametables (0 ? nt1 : nt2)
	jsr draw_platform_nametables
	
enable: ;Enable everything again
	ldx #0 ;Tells the vblanc, to tell we do not currently need to update the graphics
	stx nmi_ready

	;ENABLE rendering
	lda #%00011110
	sta PPU_MASK

	lda ppu_control_copy
	ora #%10000000
	sta PPU_CONTROL
	sta ppu_control_copy

    rts

.endproc

.proc setup_palette
    lda PPU_STATUS
    lda #$3F ;; start address in ppu for seting palette ($3F00)
    sta PPU_ADDRESS
    lda #$00
    sta PPU_ADDRESS
    
    ldx #0
loop:
	lda palette, x
	sta PPU_DATA
	inx
	cpx #32
	bcc loop

    rts
.endproc

;;;;;; Summary:
;; Function for drawing both nametables at Vblanc
;;;; Params:
;;      A -> nametable selection 0 (nt1), 1 (nt2)
;;;; Calls:
;;      draw_platform_nametable
;;;; modifies (also what the called functions modifies):
;;      A, X, Y
;;      temp_zp_byte0, 1, 2
;;;; Needs (also what the called functions need):
;;      platform_array_nametable_1
;;      platform_array_nametable_2
;;;;;; End Summary
.proc draw_platform_nametables
    ;Based on what you put in A, it will either draw the platforms in nametable 1 or 2

    ;If 0 it will draw the platforms in nametable 1, if 2 in nametable 2
    cmp #0
    bne draw_nametable_platforms_2

draw_nametable_platforms_1:
	lda #>(PPU_NAMETABLE_ONE_START-32) ;get the high byte of the Address ($2000) -> will load $20 into A ; -32 because the addition will always happen at least once
	sta platform_chosen_nametable_ppu_adress_hb ;Drawing the platforms high byte adress of the wanted nametable

	lda #<(PPU_NAMETABLE_ONE_START-32) ; now store low byte ($2000 -> stores $00) ; -32 because the addition will always happen at least once
	sta platform_chosen_nametable_ppu_adress_lb ;Drawing the platforms low byte adress of the wanted nametable

	lda #0 ;Loads 0 in is_nametable_2_used. Which will draw platforms of nametable 1
	sta is_nametable_2_used

	jsr draw_platform_nametable
    rts

draw_nametable_platforms_2:
	lda #>(PPU_NAMETABLE_TWO_START-32) ;get the high byte of the Address ($2000) -> will load $20 into A ; -32 because the addition will always happen at least once
	sta platform_chosen_nametable_ppu_adress_hb ;Drawing the platforms high byte adress of the wanted nametable

	lda #<(PPU_NAMETABLE_TWO_START-32) ; now store low byte ($2000 -> stores $00) ; -32 because the addition will always happen at least once
	sta platform_chosen_nametable_ppu_adress_lb ;Drawing the platforms low byte adress of the wanted nametable

	lda #1  ;Loads 1 in is_nametable_2_used. Which will draw platforms of nametable 2
	sta is_nametable_2_used

	jsr draw_platform_nametable
    rts

.endproc

;;;; Summary
;; Based on platform_array_nametable_1 and 2, it will put or background tile, or a platform tile into ppu vram at nametable locations
;;;; PARAM:
;;      Nothing
;;;; MODIFIES:
;;      A, X, Y
;;      temp_zp_byte 0 1 2
;;;; CALLED FUNCTIONS:
;;      draw_platform
;;;; End Summary
.proc draw_platform_nametable
;; Important!
; for setting up the nametables this way the XXXXX of ATTXXXXX of the platforms in the array cannot be at 11111 or 11110 because
; otherwise 1 or 2 parts (respectively) of the 3 tile wide platform will be drawn on the next row 
; tldr; random setting platforms XXXXX pos clamped between [00000, 11101] (inclusive)

;; What needs to be here:
; loop checking every platform in platform_array_nametable
; if active bit set -> draw it by doing:
; address ($2000 + 32 * platform_index) -> address of the active row
; get first five bytes of the platform in (platform_array_nametable + platform_index) (this is the current plaform for the row)
; so you get ATTXXXXX -> 000XXXXX in a register -> do this with and #%00011111
; idea 1: if we use 30 tiles per nametable then (240/30 = 8) meaning if we add 000XXXXX to active_row_address
; we can directly write to the right position in the nametable

    ldx #0; x = platform_array_nametable1_index


loop_platform_array_nt1:
    inx ; increment needed for the cmp statement cpy temp_zp_byte0
    stx temp_zp_byte0 ; used later to see which row the platform needs to be drawn
    dex ; restoring current platform index

    ;Based on whats defined in is_nametable_2_used, will use the correctly ram of the defined platforms
    lda platform_array_nametable_1, X ;getting the platform (ATTXXXXX) into register A
    ldy is_nametable_2_used ;Checks wether to use ram of nametable 1 or 2
    beq :+ ;If it is 0, continue (this means we use the platform ram of nametable 1)
        lda platform_array_nametable_2, X ;Otherwise use the ram of nametable 2
    :
    and #%10000000 ; getting active bit out of A (which is the current platform in the array) ; side effect A is replaced with result!
    beq platform_inactive ; in case active == 0 then result and = 0 -> Z flag set -> skip current platform
    
    ;; Start Drawing platform
    ; Get the platforms active row ($2000 + 32 * platform_index)
    ; MADE AN ERROR HERE ADDRESS IS 16 BYTES AND CANNOT BE STORED INTO A, NEED ANOTHER WAY OF PUTTING THAT IN

    lda platform_chosen_nametable_ppu_adress_hb ;Load the high byte adress in the nametable
    sta temp_zp_byte2 ; storing in temp zp register
    
    lda platform_chosen_nametable_ppu_adress_lb ;Load the low byte adress of the nametable
    sta temp_zp_byte1 ; storing in temp zp register
    ldy #0

    jmp increment_current_nt_addr

go_to_loop_platform_array_nt1:
    jmp loop_platform_array_nt1

increment_current_nt_addr: ; ($2000 + 32 * platform_index)
    lda temp_zp_byte1 ; getting previous result from addition of low byte address index platform for the nametable array
    clc ; clearing carry before addition
    adc #32 ; adding 1 full row offset to low byte ppu_nametable1 start address ; in case overflow carry will be set
    sta temp_zp_byte1 ; updating the low byte address for the index platform for the nametable array
    lda temp_zp_byte2 ; getting previous high byte index address
    adc #0 ; no clear carry, because we need carry here ; in case previous overflow -> will add 1 here
    sta temp_zp_byte2 ; store bigger part address in temp zp address
    iny
    cpy temp_zp_byte0; comparing x to y
    bne increment_current_nt_addr

    lda platform_array_nametable_1, X ; Getting the platform data in the array, at the index held by X
    ldy is_nametable_2_used ;Checks wether to use ram of nametable 1 or 2
    beq :+;If it is 0, continue (this means we use the platform ram of nametable 1)
        lda platform_array_nametable_2, X;Otherwise use the ram of nametable 2
    :

    pha ; we still need the TT for selecting the tile in pattern table
    and #%00011111 ; getting only 000XXXXX out of ATTXXXXX ; replaces A with result
    sta temp_zp_byte0
    lda temp_zp_byte1 ; getting low byte address in nametable of current platform
    clc ; clearing carry before addition ; keep clc because interrupt that doesn't restore p-register could change this
    adc temp_zp_byte0 ; Adding the XXXXX position of the platform to the row position
    sta temp_zp_byte1 ; update low byte address in nametable of current platform
    lda temp_zp_byte2 ; getting high byte address in nametable of current platform
    adc #0 ; again not clearing carry here because potential overflow
    sta temp_zp_byte2 ; update high byte address for nametable of current platform
    ; Now we have the actual address of the nametable we need to draw the platform
    ; we still need the tile index in the .chr for drawing the correct tile
    pla ; get original platform data back
    and #%01100000
    tay ; easier to compare y when basically using a switch statement here
    cpy #PLATFORM_TYPE_NORMAL
    bne :+
        lda #TILE_INDEX_START_NORMAL_PLATFORM
        sta temp_zp_byte0
        jmp start_drawing
    :
    cpy #PLATFORM_TYPE_TRANSPARENT
    bne :+
        lda #TILE_INDEX_START_TRANSPARENT_PLATFORM
        sta temp_zp_byte0
        jmp start_drawing
    :
    cpy #PLATFORM_TYPE_CLOUD
    bne :+
        lda #TILE_INDEX_START_CLOUD_PLATFORM
        sta temp_zp_byte0
        jmp start_drawing
    :
    cpy #PLATFORM_TYPE_TRAMPOLINE
    bne :+
        lda #TILE_INDEX_START_TRAMPOLINE_PLATFORM
        sta temp_zp_byte0
        jmp start_drawing
    :
    ;;;; DEBUG
    lda #0 ; in case TT didn't match then start index will start with debug symbel (index 0)
    sta temp_zp_byte0
    ;;;; END DEBUG

start_drawing:
    jsr draw_platform


platform_inactive:
    inx
    cpx #AMOUNT_PLATFORMS_PER_NAMETABLE
    bne go_to_loop_platform_array_nt1

    rts
.endproc

;;;; Summary:
;; IMPORTANT: currently does not modify reg X, if you change this and modify X pls note this will have effect for the start loading of the tiles, pls put it in stack there and pull again!!!!!!
;; update ppu vram of nametable addresses for drawing a platform (consisting of 3 tiles)
;; Note: does not draw background, only the platform
;; Param:
;;      temp_zp_byte2 -> high byte of current nametable address (passed by reference)
;;      temp_zp_byte1 -> low byte of current nametable address (passed by reference)
;;      temp_zp_byte0 -> TILE_START_INDEX
;; Modifies:
;;      PPU VRAM at nametable addresses
;;      temp_zp_byte2 -> high byte of current nametable address -> will have been updated to last tile written
;;      temp_zp_byte1 -> low byte of current nametable address -> will have been updated to last tile written
;;      A, Y registers
;;      temp_zp_byte0
;; Return:
;;      Nothing
;;;; end
.proc draw_platform
    ldy #0 ; Y will be the tile index (0, 1, 2), given platform is 3 tiles long. platform pivot position is the left tile
    lda temp_zp_byte0
    pha ; push the start tile index onto the stack
tile_loop: ; start iterating loop
    ; here the tile will be put into the nametable at the VRAM address stored currently into
    ; updating the ppu VRAM at the nametable address ; (here the TT (of ATTXXXXX) could be implemented later (for nametable drawing it would mean another tile index offset))
    lda PPU_STATUS ; resetting ppu write latch
    lda temp_zp_byte2 ; loading in high byte of current nametable address
    sta PPU_ADDRESS ; writing to ppu
    lda temp_zp_byte1 ; loading in low byte of current nametable address
    sta PPU_ADDRESS ; writing to ppu
    pla ; get start tile index back from the stack
    pha ; push it back on the stack
    sty temp_zp_byte0; + Y (Y being current tile index offset)
    clc
    adc temp_zp_byte0
    sta PPU_DATA ; write tile index to ppu

    ; increment the nametable address by 1 so next tile is next to previous tile
    lda temp_zp_byte1
    clc
    adc #1
    sta temp_zp_byte1
    lda temp_zp_byte2
    adc #0 ; in case overflow also increment high byte of address nametable
    sta temp_zp_byte2

    iny
    cpy #PLATFORM_WIDTH ; the tile width
    bne tile_loop

    pla ; pull tile index back from stack
    rts
.endproc

;;;; Summary:
;; Redraws row in nametable by params (currently background + platforms in platform array), if refreshed is needed
;; Params:
;;      refresh_platform_param : -BNIIIII :
;;                                  B: is refreshing needed: (!= 0 ? yes : no)
;;                                  N: at what nametable: (== 0 ? nt1 : nt2)
;;                                  I: at what row? (just how int presented) [0 - 29] inclusive
;; Modifies:
;;      nametables in ppu VRAM
;;      temp_zp_byte1 ; Low byte nametable address in ppu VRAM
;;      temp_zp_byte2 ; High byte nametable address in ppu VRAM
;;      temp_zp_byte0 ; Tile index
;;      A, X, Y register
;; Returns:
;;      Nothing
;; Reads:
;;      platforms_array_nt (1 & 2)
;; Needs:
;;      TEMP: BACKGROUND_TILE_INDEX
;;      start index tile for platform in .chr
;;;; end
.proc redraw_nametable_row_buffer
    lda refresh_platform_param ; -BNIIIII (look in summary)
    and #%01000000 ; getting only B out of here
    bne :+
        ; in case A == 0 ; means no refresh needed
        rts
:

    ;; Go over buffer and store into ppu vram
    ldx #2 ; to start looping over the buffer ; start at 2 to avoid the hb and lb address inside the buffer
    ;lda ppu_control_copy
	;sta PPU_CONTROL 
    lda PPU_STATUS ; resetting ppu write latch
    lda refresh_row_buffer
    sta PPU_ADDRESS ; writing to ppu
    lda refresh_row_buffer + 1
    sta PPU_ADDRESS ; writing to ppu
go_over_buffer:
    
    lda refresh_row_buffer, X ; get the correct tile out of the buffer
    sta PPU_DATA ; write tile index to ppu

    inx ; increment the loop counter
    cpx #(NAMETABLE_X_TILES + 2); check if not at last tile in row ; -1 because start at 0 (+2 because we start at x=2)
    bcc go_over_buffer ; bcc, because X >=  -> sets carry (avoid inf loop)

    lda #0
    sta refresh_platform_param ; resetting the param, basicaly saying the refresh is handled in this vblanc, as to not refresh again next vblanc
    rts
.endproc

.proc scroll_behaviour

    lda PPU_STATUS ;Restores the toggle write
    lda #0 ; sets A to 0 as scroll position x should always be 0
    sta PPU_SCROLL ; actually loads in A which is 0
    lda scroll_y ; loads the scroll_y into the y position of ppu_scroll
    sta PPU_SCROLL ; actually loads the scroll_y

    lda players_movement ; loads player_movement into A 
    and #%00001000 ; to check if the A bit is on or off
    cmp #%00001000
    beq :+ ; branches of A is off, meaning no nametable scroll_y adding switch needs to happen
        lda players_movement + 1 ; loads player_movement into A 
        and #%00001000 ; to check if the A bit is on or off
        cmp #%00001000
        bne :++
    :
        lda ppu_control_copy ; loads the copy of ppu_control into A
        eor #%00000010 ; switched which nametable is currently being added from
	    sta PPU_CONTROL ; stores the new result into ppu_control
	    sta ppu_control_copy ; stores a copy of ppu_control

        lda players_movement ; loads player_movement into A
        and #%11110111 ; sets the A bit to be 0 again bc the nametable adding got switched
        sta players_movement ; stores updated player_movement

        lda players_movement + 1 ; loads player_movement into A
        and #%11110111 ; sets the A bit to be 0 again bc the nametable adding got switched
        sta players_movement + 1 ; stores updated player_movement
:
    
continue: ; continue label
    rts ; return back to the o

.endproc

.proc clear_background
;Clear the background to the base value, so we dont have clutter when starting the gameplay loop.

ldx #0 ;Load our loop idx 0

lda PPU_STATUS ;Load the status flag
lda #>PPU_NAMETABLE_ONE_START ;Get the high byte of where to draw
sta PPU_ADDRESS ;Store
lda #<PPU_NAMETABLE_ONE_START ;Get the low byte of where to draw
sta PPU_ADDRESS ;Store

lda #START_SCREEN_TILE ;Load which tile we want to write to.

loop_x:
ldy #0 ;Load into y 0, which is our Y loop
cpx #32 ;Check if we went over all the rows
beq end ;If so end
    inx ;Else increment x
    jmp loop_y ;Do the y loop

loop_y:
sta PPU_DATA ;Store our tile data in the correct position, auto increments!
cpy #29 ;Check if we did it 30 times
beq loop_x ;If so do back the X loop
    iny ;If not increment y
    jmp loop_y ;Continue the loop

end:
rts
.endproc