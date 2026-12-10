;;;; Summary:
;; updating platform bytes in nametable at runtime:
;; checks if refresh of a row is needed, based on how much the viewport went up
;; function will update the platform_nametable_arrays with a new platform at the row where refresh is needed (if refresh is needed)
;; function will call buffer_nametable_row that will make a buffer of tile indexes for 1 row to be drawn into ppu vram
;; 
;; check: will keep a previous y changed zp byte and checks if distance between current scroll_y and 'prev y changed' is bigger then 8 (TILE_HEIGHT) pixels
;; only then it will update the row ( to avoid updating a row each frame )
;;
;; Params: None
;; Return: None
;; Modifies:
;;    zp platform_array_nametable_1
;;    zp platform_array_nametable_2
;;    zp last_y_grid_value_on_refresh
;;    reg A, X, Y
;;    refresh_platform_param
;; Temp zp byte use:
;;      calls function buffer_nametable_row, which uses:
;;          temp_zp_byte0
;;          temp_zp_byte1
;; Reads:
;;    scroll_y: getting current scroll y value in pixels of viewport
;;    ppu_control_copy: second to last byte: to see which nametable is currently in use
;; Needs: 
;;      last_y_grid_value_on_refresh
;;      refresh_platform_param (-BNIIIII)
;;      PLATFORM_REFRESH_ROW_Y_OFFSET (!! in rows not in pixels !!)
;;      TILE_HEIGHT
;;;; end

.proc update_new_platform_runtime

    ;; ppu control bit 6 has current nametable viewport is on (bits: [0-7])

    ;; check if a row is not already setup for refreshing at vblanc
    lda refresh_platform_param
    and #%01000000 ; -BNIIIII (be being flag if refresh is needed)
    beq :+
        ; in case B is set -> row already set for refreshing and this function has to wait till next frame
        rts
    :

    ;; check that scroll_y is a legal value
    lda scroll_y
    sec
    sbc #240
    bcc :+
        ; if no overflow 0 -> 255 occurred -> scroll_y > 239
        rts
    :
    ;; end check

    ; check wether get_current_tile_index_y(scroll_y) > last_y_grid_value_on_refresh
    ; then refresh
    lda scroll_y
    sta temp_zp_byte0 ; parameter for function underneath
    jsr get_platform_index_at_y ; returns temp_zp_byte0 with world Y -> grid Y

    ;; check the difference this scroll_y grid y-pos and grid y-pos of previous refresh
    lda last_y_grid_value_on_refresh ; remember scrolling bottom to top means decrementing from scroll (so last_value - current_value to get distance between, cuz last_value>current_value)
    cmp temp_zp_byte0
    bne :+
        ;; in case (last grid y) == (current grid y), we are still on the same row that already has been refreshed 
        rts
    :
    ;; if we get here it means we scrolled up a tile, and we need to refresh
    ldy #0 ; y is keeping track of nametable switch for refresh is needed
    ; in case last grid y > current grid y -> in the same nametable scroll_y is pointing to a row above the previously refreshed row
    ; in case last grid y < current grid y -> in the other nametable scroll_y is pointing to a row above the previously refreshed row in the new nametable, meaning the new row is in the next nametable
    cmp temp_zp_byte0
    bcs :+
        ; in case next row is on next nametable -> set y to be nametable switch needed
        iny ; y now equals 1
    :

    lda temp_zp_byte0
    sta last_y_grid_value_on_refresh ; setting last refreshed row to current row

    ;; now we will find the tile where the row needs refreshing (PLATFORM_REFRESH_Y_ROW_OFFSET is the offset above the viewport where the actual refresh happens)
    ;; remember y goes from top, so we need to subtract the offset from current current row the scroll is on
    ;; and if overflow occurs then we need to add 30 to it and change nametable to the non active one
    sec ; set carry before subtraction
    sbc #PLATFORM_REFRESH_Y_ROW_OFFSET ; now we have what row we need to refresh, if negative -> different nametable: see below
    bcs :++
        clc
        adc #30 ; we add 30 if negative to get the correct row on the next nametable (e.g.: -1 + 30 = 29 (which is the corresponding tile on next nt))
        cpy #0
        beq :+
            ; in case y == 1 already -> set to no nametable switch needed
            ldy #0
            jmp :++
        :
            ; in case y == 0 -> set nametable switch needed
            iny ; y equals 1 now
:
    tax
    ;; Now x = row that needs refreshing
    ;; y = nt switch needed?
    lda ppu_control_copy
    and #%00000010 ; getting current nt of viewport out of there
    cpy #0
    beq :+
        ; in case nt switch needed (y != 0):
        eor #%00000010 ; switching nt
:
    ; now A == 0 -> nt1
    ; A == 1 -> nt2
    
    ;; setting up redrawing current nametable row (param to be used both in setting up buffer and in vblanc to put new row into nametable)
    ;; refresh_platform_param : -BNIIIII :
    ;;                                  B: is refreshing needed: (!= 0 ? yes : no)
    ;;                                  N: at what nametable: (== 0 ? nt1 : nt2)
    ;;                                  I: at what row? (just how int presented) [0 - 29] inclusive
    tay
    txa ; get current row that needs refreshing into A (the IIIII in -BNIIIII)
    cpy #0
    beq :+
        ; in case y != 0 -> set nt to nt2
        ora #%00100000 ; will toggle nt2 in use on (the N in -BNIIIII)
:
    ;; now -BNIIIII only needs B left
    ora #%01000000 ; -> setting refresh needed (B) to on

    sta refresh_platform_param ; storing it inside the parameter for the buffer_nametable_row and vblanc refresh to handle

    ;; now reloading a random platform in the platform_array_nt:
    ;; Needs following Param:
    ;;    reg A: random byte (from random generator)
    ;;    reg Y: nt selection: == 0 -> nt1 ; else: nt2 --> already set
    ;;    reg X: current Row ( = index in array = row in nametable ) --> already set

    lda #1
    sta temp_zp_byte1 ; param deciding direction of filling -> 0 : top down ; !0 -> bottom up | for load_random_platform_in_array
    jsr create_random_number ; calling this before setting up the register parameters, so they don't get overwritten
    lda random_number_lb ; a = param: random byte ; currently always making a new random number, could be optimized !! TODO
    jsr load_random_platform_in_array ; is a function that is reused from C_Start_Functions

    jsr buffer_nametable_row ; put new row into a buffer to then get transferred to ppu vram at vblanc
    rts
.endproc


;;;; Summary:
;; Puts row in buffer by params (currently background + platforms in platform array), if refreshed is needed
;; Params:
;;      refresh_platform_param : -BNIIIII :
;;                                  B: is refreshing needed during vblanc: (!= 0 ? yes : no)
;;                                  N: at what nametable: (== 0 ? nt1 : nt2)
;;                                  I: at what row? (just how int presented) [0 - 29] inclusive
;; Modifies:
;;      refresh_row_buffer -> vblanc function will take care of this buffer and put it into vram
;;      temp_zp_byte1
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
.proc buffer_nametable_row
    ;;; constants:
    HB_NAMETABLE_START = refresh_row_buffer
    LB_NAMETABLE_START = (refresh_row_buffer + 1)
    ;;TEMP background tile
    ;BACKGROUND_TILE_INDEX = 0 ; for debugging with debugging symbol
    BACKGROUND_TILE_INDEX = 8 ; ASK
    ;;; end constants

    ; getting only the row/index out of the parameter:
    lda refresh_platform_param ; -BNIIIII (look in summary)
    and #%00011111 ; -00IIIII
    sta temp_zp_byte0 ; store it to temp_zp_byte0, will be used 3 times more in this function

    ;;; Setup the correct address for where in the nametable to draw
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
    sta temp_zp_byte1 ; store the correct platform data onto stack for later
    stx HB_NAMETABLE_START ; store high byte of ppu VRAM (nametable) address
    sty LB_NAMETABLE_START ; store low byte of ppu VRAM (nametable) address
    ;; END IF

    ; check if we need to add to row 0

    ;; Add row offset to nametable address in PPU vram
    ;; So we know at what address to draw corresponding to what ROW needs updating
    ldx #0 ; use X to increment over at what row we are
:
    cpx temp_zp_byte0 ; compare X to the row index , remember row index is into temp_zp_byte0
    beq :+ ; in case X is not yet equal to the row index offset, in case equal then get out of loop
    lda LB_NAMETABLE_START ; get current lb address
    clc ; clearing carry before addition
    adc #NAMETABLE_X_TILES
    sta LB_NAMETABLE_START ; add offset of a row to lb nametable address of ppu vram
    lda HB_NAMETABLE_START ; get current hb address
    ; not clearing carry here we need the overflow (16-bit address)
    adc #0 ; applying overflow if needed
    sta HB_NAMETABLE_START ; update hb address if needed
    inx
    jmp :-
:


    ;;; Putting the tiles into the buffer:
    lda temp_zp_byte1 ; get correct tile data back (in form ATTXXXXX)
    and #%00011111 ; getting only the X-pos from the platform data
    sta temp_zp_byte0 ; for knowing when to draw platform or background in the loop underneath
    ldx #0 ; X will iterate over the tiles in the specific row

put_tile_in_row_loop:
    ;; BEGIN IF to check if need to draw platform or background
    cpx temp_zp_byte0
    beq :+ ; X == column_index -> draw platform
        ; in case X != begin position platform -> draw background at this tile
        lda #BACKGROUND_TILE_INDEX
        sta refresh_row_buffer + 2, X ; put background tile into buffer at correct position
        jmp continue_put_tile_in_row_loop
    :
        ; in case X == begin position platform -> draw platform at this tile instead

        ;; check if tile active
        lda temp_zp_byte1 ; get tile data
        and #%10000000 ; get A-flag
        bne :+
            ; in case A not set -> not active -> put background tile and continue
            lda #BACKGROUND_TILE_INDEX
            sta refresh_row_buffer + 2, X ; put background tile into buffer at correct position
            jmp continue_put_tile_in_row_loop
    :

        dex ; decrementing X here for making the loop work
        ldy #0
    platform_into_buffer_loop:
            iny ; loop counter
            inx ; incrementing to get the correct offset in buffer

            ;; we are getting the correct type here, so we know what tile to put into the buffer
            lda temp_zp_byte1 ; get tile data back
            and #%01100000
            cmp #PLATFORM_TYPE_NORMAL
            bne :+
                lda #(TILE_INDEX_START_NORMAL_PLATFORM - 1) ; -1 because y goes from 1 to 3
                jmp put_in_buffer
            :
            cmp #PLATFORM_TYPE_TRANSPARENT
            bne :+
                lda #(TILE_INDEX_START_TRANSPARENT_PLATFORM - 1) ; -1 because y goes from 1 to 3
                jmp put_in_buffer
            :
            cmp #PLATFORM_TYPE_CLOUD
            bne :+
                lda #(TILE_INDEX_START_CLOUD_PLATFORM - 1) ; -1 because y goes from 1 to 3
                jmp put_in_buffer
            :
            cmp #PLATFORM_TYPE_TRAMPOLINE
            bne :+
                lda #(TILE_INDEX_START_TRAMPOLINE_PLATFORM - 1) ; -1 because y goes from 1 to 3
                jmp put_in_buffer
            :
            ;;;; DEBUG
            lda #255 ; in case TT didn't match then start index will start with debug symbol tile (index 0)
            ;;;; END DEBUG
        
        put_in_buffer:
            sty temp_zp_byte2
            clc ; clearing carry before addition
            adc temp_zp_byte2 ; getting the correct tile offset to put into the correct place in the buffer

            sta refresh_row_buffer + 2, X ; put platform tile into buffer at correct position
            cpy #PLATFORM_WIDTH ; to see we are not at last tile of platform (not -1, because y goes from 1 - 3)
            bne platform_into_buffer_loop

    continue_put_tile_in_row_loop:
    ;; END IF

    inx ; increment the loop counter
    cpx #NAMETABLE_X_TILES ; check if not at last tile in row ; -1 because start at 0
    bcc put_tile_in_row_loop ; X >= amount of tiles -> carry set

    rts
.endproc

;;;; Summary:
;;      To be called when collided with a platform of type cloud TT == 11
;;      In this case this function will set the A bit to unactive (0)
;;      And set it up for removal from the nametable on next Vblanc
;;      for refreshing the buffer and the vblanc, the current byte parameter is needed again: -BNIIIII
;;                                  B = refresh needed
;;                                  N = nametable
;;                                  I = the selected row
;;;; PARAM:
;;      temp_zp_byte2 = which nt the platform is in
;;      X = the row of the platform in the array
;;;;
.proc collide_with_cloud_platform
    lda temp_zp_byte2 ; load the nametable y from temp_zp_byte2
    bne :+
        ; nametable y is 0 -> nt 1
        sta platform_array_nametable_1, X ; storing a byte with bit 7 (A in ATTXXXXX) set to 0 -> rendering it inactive
        lda #%01000000 ; -BNIIIII -> sets up refresh needed and nametable
        jmp :++
    :
        ; nametable y is 1 -> nt2
        lda #%01100000 ; already setting the byte for the vblanc and the buffer, (given bit 7 is 0, we could put this also back into nametable array to stop it colliding (inactive platform))
        sta platform_array_nametable_2, X ; storing a byte with bit 7 (A in ATTXXXXX) set to 0 -> rendering it inactive
    :
    clc ; clearing carry before addition
    stx temp_zp_byte2 ; because we need to add it to A
    adc temp_zp_byte2 ; we now have the correct -BNIIIII in A
    sta refresh_platform_param ; vblanc function will check this as well
    jsr buffer_nametable_row ; setup buffer

play_cloud_sound:
    lda #CLOUD_DISAPPEAR_SOUND_INDEX
    ldx #SOUND_CHANNEL1
    jsr play_sfx
    
    rts
.endproc