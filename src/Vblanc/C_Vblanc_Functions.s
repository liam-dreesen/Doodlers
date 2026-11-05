;*****************************************************************
; Functions
;*****************************************************************

.proc draw_platform_nametables
    ;Based on what you put in A, it will either draw the platforms in nametable 1 or 2


    ;RELIES ON THE FACT THAT YOU PUT IN A, 0 or 1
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
    .proc choose_ram_1 
    lda platform_array_nametable_1, X ;getting the platform (ATTXXXXX) into register A
    ldy is_nametable_2_used ;Checks wether to use ram of nametable 1 or 2
    beq :+ ;If it is 0, continue (this means we use the platform ram of nametable 1)
        lda platform_array_nametable_2, X ;Otherwise use the ram of nametable 2
    .endproc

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

    .proc choose_ram_2
    lda platform_array_nametable_1, X ; Getting the platform data in the array, at the index held by X
    ldy is_nametable_2_used ;Checks wether to use ram of nametable 1 or 2
    beq :+;If it is 0, continue (this means we use the platform ram of nametable 1)
        lda platform_array_nametable_2, X;Otherwise use the ram of nametable 2
    .endproc

    :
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

    jsr draw_platform


platform_inactive:
    inx
    cpx #AMOUNT_PLATFORMS_PER_NAMETABLE
    bne loop_platform_array_nt1

    rts
.endproc

;;;; Summary:
;; IMPORTANT: currently does not modify reg X, if you change this and modify X pls note this will have effect for the start loading of the tiles, pls put it in stack there and pull again!!!!!!
;; update ppu vram of nametable addresses for drawing a platform (consisting of 3 tiles)
;; Note: does not draw background, only the platform
;; Param:
;;      temp_zp_byte2 -> high byte of current nametable address (passed by reference)
;;      temp_zp_byte1 -> low byte of current nametable address (passed by reference)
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
: ; start iterating loop
    ; here the tile will be put into the nametable at the VRAM address stored currently into
    ; updating the ppu VRAM at the nametable address ; (here the TT (of ATTXXXXX) could be implemented later (for nametable drawing it would mean another tile index offset))
    lda PPU_STATUS ; resetting ppu write latch
    lda temp_zp_byte2 ; loading in high byte of current nametable address
    sta PPU_ADDRESS ; writing to ppu
    lda temp_zp_byte1 ; loading in low byte of current nametable address
    sta PPU_ADDRESS ; writing to ppu
    lda #TILE_INDEX_START_NORMAL_PLATFORM; get tile index + X (X being current tile index offset)
    sty temp_zp_byte0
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
    bne :-

    rts
.endproc

;;;; Summary:
;; For know just draws black tile at a fixed index
;; PARAM: (could be more if background is prettier)
;;      temp_zp_byte2 ; hb of address of nametable in ppu vram to draw background tile to
;;      temp_zp_byte1 ; lb
;; MODIFIES:
;;      reg A
;; RETURNS:
;;      Nothing
;;;; end
.proc draw_back_ground_tile
    ;; TEMP: background tile
    BACKGROUND_TILE_INDEX = 0
    ;; end TEMP

    lda PPU_STATUS ; resetting ppu write latch
    lda temp_zp_byte2 ; loading in high byte of current nametable address
    sta PPU_ADDRESS ; writing to ppu
    lda temp_zp_byte1 ; loading in low byte of current nametable address
    sta PPU_ADDRESS ; writing to ppu
    lda #BACKGROUND_TILE_INDEX
    sta PPU_DATA ; write tile index to ppu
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
;;      temp_zp_byte1 ; high byte nametable address in ppu VRAM
;;      temp_zp_byte2 ; low byte nametable address in ppu VRAM
;;      temp_zp_byte0 
;;      A, X, Y register
;; Returns:
;;      Nothing
;; Reads:
;;      platforms_array_nt (1 & 2)
;; Needs:
;;      TEMP: BACKGROUND_TILE_INDEX
;;      start index tile for platform in .chr
;;;; end
.proc redraw_nametable_row
    lda refresh_platform_param ; -BNIIIII (look in summary)
    and #%01000000 ; getting only B out of here
    bne :+
        ; in case A == 0 ; means no refresh needed
        rts
:

    ; getting only the row/index out of the parameter:
    lda refresh_platform_param ; -BNIIIII (look in summary)
    and #%00011111 ; -00IIIII
    sta temp_zp_byte0 ; store it to temp_zp_byte0, will be used 3 times more in this function

    ;; BEGIN IF to check what nt to use -> to set nt address and get current platform data from row index
    tax ; store row into x
    lda refresh_platform_param ; -BNIIIII (look in summary)
    and #%00100000 ; getting only N out of here (A == 0 ? nt1 : nt2)
    bne :+
        ; in case argument == 0 -> nt1
        lda platform_array_nametable_1, X ; X holds the index to the platform array (nt1)
        ldx #>PPU_NAMETABLE_ONE_START
        ldy #<PPU_NAMETABLE_ONE_START
        jmp :++
:
        ; else in case argument != 0 -> nt2
        lda platform_array_nametable_2, X ; X holds the index to the platform array (nt2)
        ldx #>PPU_NAMETABLE_TWO_START
        ldy #<PPU_NAMETABLE_TWO_START
:
    pha ; store the correct platform data onto stack for later
    stx temp_zp_byte2 ; store high byte of ppu VRAM (nametable) address in temp_zp_byte2, (know this is also param for draw_platform)
    sty temp_zp_byte1 ; store low byte of ppu VRAM (nametable) address in temp_zp_byte1, (know this is also param for draw_platform)
    ;; END IF

    ; check if we need to add to row 0

    ;; Add row offset to nametable address in PPU vram
    ;; So we know at what address to draw corresponding to what ROW needs updating
    ldx #0 ; use X to increment over at what row we are
:
    cpx temp_zp_byte0 ; compare X to the row index , remember row index is into temp_zp_byte0
    beq :+ ; in case X is not yet equal to the row index offset, in case equal then get out of loop
    lda temp_zp_byte1 ; get current lb address
    clc ; clearing carry before addition
    adc #NAMETABLE_X_TILES
    sta temp_zp_byte1 ; add offset of a row to lb nametable address of ppu vram
    lda temp_zp_byte2 ; get current hb address
    ; not clearing carry here we need the overflow (16-bit address)
    adc #0 ; applying overflow if needed
    sta temp_zp_byte2 ; update hb address if needed
    inx
    jmp :-
:

    ;;
    pla ; get correct tile data back (in form ATTXXXXX)
    tax ; we still need the tile data
    and #%10000000
    bne platform_is_active ; platform is active in case A != 0
        ; in case ATTXXXXX starts with A set to 0 -> means inactive -> setting local copy XXXXX at reg X to 11111 (equaling 32 (outside of iteration -> results in no platform drawn))
        txa
        ora #%00011111 ; setting platform out of range
        tax
platform_is_active:
    txa ; getting platform data back, A in ATTXXXXX now doesn't matter
    ;;; handle type here
    ;;;
    and #%00011111 ; getting only the X-pos from the platform data
    sta temp_zp_byte0 ; for knowing when to draw platform or background in the loop underneath
    ldx #0 ; X will iterate over the tiles in the specific row

draw_tile_in_row_loop:
    ;; BEGIN IF to check if need to draw platform or background
    cpx temp_zp_byte0
    beq :+ ; X == column_index -> draw platform
        ; in case X != begin position platform -> draw background at this tile
        jsr draw_back_ground_tile
        jmp :++
    :
        ; in case X == begin position platform -> draw platform at this tile instead
        lda temp_zp_byte0
        pha

        jsr draw_platform
        txa ; for correctly offsetting x
        clc ; clear carry before addition
        adc #(PLATFORM_WIDTH - 1) ; offsetting X with platform_Width because platform bigger then 1 tile (-1 because x gets incremented at end loop anyway)
        tax ; setting x correctly
        ; given temp_zp_byte1 and 2 already are offset because of the drawplatform, no need to increment them here too

        pla
        sta temp_zp_byte0
    :
    ;; END IF

    ;; knowing what nt address to write to i do the following way, because draw_platform requires temp_zp_byte2 and 1 to be set to the current tile in the nametable
    ;; otherwise i would have transfered X to A and handled overflow a bit different
    ;; and i would have had to change how both draw_platform and the initial platform nt setup works
    inc temp_zp_byte1 ; add the tile - offset on the current row to it
    lda temp_zp_byte1 ; inc does not set V or N flags, only seems to update Z-flag, but I load it into A just to be sure
    bne :+
        ; in case the lb address overflows -> it will be equal to #0 -> so inc hb address
        inc temp_zp_byte2 ; incrementing the hb address in case overflow
:
    inx ; increment the loop counter
    cpx #(NAMETABLE_X_TILES - 1) ; check if not at last tile in row ; -1 because start at 0
    bne draw_tile_in_row_loop

    lda #0
    sta refresh_platform_param ; resetting the param, basicaly saying the refresh is handled in vblanc
    rts
.endproc

.proc scroll_behaviour

    lda PPU_STATUS ;Restores the toggle write
    lda #0 ; sets A to 0 as scroll position x should always be 0
    sta PPU_SCROLL ; actually loads in A which is 0
    lda scroll_y ; loads the scroll_y into the y position of ppu_scroll
    sta PPU_SCROLL ; actually loads the scroll_y

	lda scroll_y ; loads scroll_y into a
	cmp #239 ; compared if scroll_y is equal to 239
	bne continue ; if not equal skip the rest of this code
	lda ppu_control_copy ; loads the copy of sppu_control into A
	eor #%00000010 ; switched which nametable is currently being added from
	sta PPU_CONTROL ; stores the new result into ppu_control
	sta ppu_control_copy ; stores a copy of ppu_control
    
continue: ; continue label
    rts ; return back to the o

.endproc
