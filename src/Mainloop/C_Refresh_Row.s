;;;; Summary:
;; updating platform bytes in nametable at runtime:
;; function will update the platforms in the platform_nametable_arrays and redraw them
;; in one single nametable row only, will be based on current y_scroll parameter (updated by player movement)
;; 
;; check: will keep a 'previous y changed' zp byte and checks if distance between current scroll_y and 'prev y changed' is bigger then 8 (TILE_HEIGHT) pixels
;; only then it will update the row ( to avoid updating a row each frame )
;;
;; Params: None
;; Return: None
;; Modifies:
;;    zp platform_array_nametable_1
;;    zp platform_array_nametable_2
;;    zp refresh_platforms_last_row
;;    zp last_y_scroll_value_on_refresh
;;    reg A, X, Y
;;    refresh_platform_param
;; Temp zp byte use: None
;; Reads:
;;    scroll_y: getting current scroll y value in pixels of viewport
;;    ppu_control_copy: second to last byte: to see which nametable is currently in use
;;    PLATFORM_REFRESH_ROW_Y_OFFSET: an offset above the current viewport at where the tiles are refreshed in rows, not pixels!!!!
;; Needs: zp RAM to be reset to #0 at startup
;;;; end

.proc update_new_platform_runtime

   ;; ppu control bit 6 has current nametable viewport is on (bits: [0-7])

   ;; check the difference between scroll
   lda scroll_y
   sec ; setting carry before subtraction
   sbc last_y_scroll_value_on_refresh ; subtract to see if difference is bigger then tile-height
   bvc :+ ; if not overflowing
      ;; in case of overflow (now negative number), basically take abs()
      eor #255 ; flipping bits to get it positive
      clc ; clear carry before addition
      adc #1 ; incrementing a by 1 to get correct difference between two y_scroll values
:
   sec ; setting carry before subtraction
   sbc #(TILE_HEIGHT-1) ; seeing if we scrolled an entire tile height up (-1 because 0 is flagged negative)
   bpl :+
      ;; in case we did not scroll 1 tile up, we just return
      rts
:
   ;; if we get here it means we scrolled up 1 tile, and we need to refresh
   lda scroll_y
   sta last_y_scroll_value_on_refresh

   inc refresh_platforms_last_row

   ;; setting up params for resetting platform in platforms_array_nt
   jsr create_random_number ; calling this before setting up the register parameters, so they don't get overwritten
   lda ppu_control_copy
   and #%00000010 ; only need the current nt
   tay ; y = param: current nt array that needs redrawing ( == 0 -> nt1 else -> nt2 )
   ldx refresh_platforms_last_row ; x = param -> current row/index that needs reloading
   lda random_number_lb ; a = param: random byte ; currently always making a new random number, could be optimized !! TODO
   jsr load_random_platform_in_array ; is a function that is reused from C_Start_Functions

   ;; end

   ;; setting up redrawing current nametable row
   ;; refresh_platform_param : -BNIIIII :
   ;;                                  B: is refreshing needed: (!= 0 ? yes : no)
   ;;                                  N: at what nametable: (== 0 ? nt1 : nt2)
   ;;                                  I: at what row? (just how int presented) [0 - 29] inclusive
   lda refresh_platforms_last_row ; get current row in A (will populate ---IIIII) in refresh_platform_param
   ora #%01000000 ; tell that refresh is needed: toggle B on
   cpy #0
   bne :+
      ; in case y = nametable2 used? is not 0 -> use nt2
      ora #%00100000 ; toggle nt2 on
:

   sta refresh_platform_param ; storing it inside the parameter for the buffer_nametable_row and vblanc refresh to handle
   jsr buffer_nametable_row ; put new row into a buffer to then get transferred to ppu vram at vblanc
   rts ; not forgetting it this time
.endproc


;;;; Summary:
;; Puts row in buffer by params (currently background + platforms in platform array), if refreshed is needed
;; Params:
;;      refresh_platform_param : VBNIIIII :
;;                                  B: is refreshing needed during vblanc: (!= 0 ? yes : no)
;;                                  N: at what nametable: (== 0 ? nt1 : nt2)
;;                                  I: at what row? (just how int presented) [0 - 29] inclusive
;; Modifies:
;;      refresh_row_buffer -> vblanc function will take care of this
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
    BACKGROUND_TILE_INDEX = 0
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
        lda BACKGROUND_TILE_INDEX
        sta refresh_row_buffer + 2, X ; put background tile into buffer at correct position
        jmp continue_put_tile_in_row_loop
    :
        ; in case X == begin position platform -> draw platform at this tile instead

        ;; check if tile active
        lda temp_zp_byte1 ; get tile data
        and #%10000000 ; get A-flag
        bne :+
            ; in case A not set -> not active -> put background tile and continue
            lda BACKGROUND_TILE_INDEX
            sta refresh_row_buffer + 2, X ; put background tile into buffer at correct position
            jmp continue_put_tile_in_row_loop
    :

        dex ; decrementing X here for making the loop work
        ldy #0
    platform_into_buffer_loop:
            iny ; loop counter
            inx ; incrementing to get the correct offset in buffer

            lda #(TILE_INDEX_START_NORMAL_PLATFORM-1) ; (-1, because y goes from 1 - 3)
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