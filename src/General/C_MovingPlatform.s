;*****************************************************************
; Moving Platform
;*****************************************************************

;;;;
;;;; TEMP MACROS
;;;;
AMOUNT_MOVING_PLATFORMS = 13
LENGTH_MOVING_PLATFORM = 3 ; length in tiles for one moving platform (will be the amount of sprite one moving platform takes up)
START_SPRITE_MOVING_PLATFORM_CHR = 48 ; the tile in the chr where the moving platform's data starts
START_SPRITE_INDEX_MOVING_PLATFORM_OAM = 24 ; reserving sprite index 20 - 22 in oam for the (first?) moving platform
PALETTE_MOVING_PLATFORM = 1 ; based on sprite palette defined in NESJump.s
OAM_ACCESS_Y_POS = 0
OAM_ACCESS_SPRITE = 1
OAM_ACCESS_PALETTE = 2
OAM_ACCESS_X_POS = 3
;;;;

;;;;;; Summary:
;; Function that will initialize the sprites of the moving platform from the chr into "oam" in working ram
;; Changing the sprite and palette of the oam starting from START_SPRITE_INDEX_MOVING_PLATFORM_OAM in the oam
;; This will set up AMOUNT_MOVING_PLATFORMS amount of moving platforms in oam to be used in game
;; Keeping their position off screen
;;;; Params:
;;      None
;;;; Modifies:
;;      oam
;;      temp_zp_byte0
;;      A, X, Y
;;;; Returns:
;;      None
;;;; Needs:
;;      Space in oam
;;      AMOUNT_MOVING_PLATFORMS
;;      START_SPRITE_MOVING_PLATFORM_CHR
;;      START_SPRITE_INDEX_MOVING_PLATFORM_OAM
;;      PALETTE_MOVING_PLATFORM
;;      LENGTH_MOVING_PLATFORM
;;;;;; End Summary
.proc initialize_moving_platforms
    lda #>oam ; loading high byte of oam -> given it is 256 bytes big the high byte won't ever change, so we can keep it as is
    sta enemies_initialize_oam_adress + 1 ; storing this in the hight byte of the temporary address used for initializing in oam; + 1-> for indexing later with y (because oam is 16 bit address (temp_zp1 will act as an offset -> so $02 + $__ (give oam starts at $0200)))
    lda #<oam ; loading the low byte of oam, should be $00
    sta enemies_initialize_oam_adress

    ; we will use y to offset to the current oam address
    ldy #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + OAM_ACCESS_SPRITE) ; * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
    ldx #0 ; will keep track of the amount of complete moving platforms in the oam
    put_moving_platform_sprite_in_oam:
        cpx #AMOUNT_MOVING_PLATFORMS
        bcs moving_platorms_init_completed ; in case the platform number we just handled > amount platforms we want -> exit this function 
        inx ; says we are at next moving platform
        lda #START_SPRITE_MOVING_PLATFORM_CHR
        sta temp_zp_byte0 ; temp_zp0 is going to hold which sprite in the chr we want to put into the oam in the loop underneath 
        put_chr_tile_in_oam:
            ;; putting in chr tile and palette
            lda temp_zp_byte0 ; getting sprite chr index we need
            sta (enemies_initialize_oam_adress), Y ; the -1 will cause it to 
            iny ; y will now point to the palette of the sprite in oam
            lda #PALETTE_MOVING_PLATFORM
            sta (enemies_initialize_oam_adress), Y

            ;; increasing y for iterating
            iny ; increasing y by 3, because the next sprite data in oam starts there
            iny ; doing iny three times is both easier to read and takes less instructions then transferring to A and adding 3 to it
            iny

            ;; checking the end of the loop reached
            lda temp_zp_byte0
            cmp #(START_SPRITE_MOVING_PLATFORM_CHR + LENGTH_MOVING_PLATFORM - 1) ; check if we added all of the tiles in chr into oam
            bcs put_moving_platform_sprite_in_oam ; in case current chr tile >= max chr tile for moving platform, then move to second
            ; in case not on last chr tile
            inc temp_zp_byte0 ; go to next tile in chr
            jmp put_chr_tile_in_oam ; continue for next tile in chr
    moving_platorms_init_completed:
        rts
.endproc

;;;;;; Summary:
;; Function that will activate (put y = 0 and x to random x) for the next platform that is currently not on screen (if any, otherwise will just return)
;; return value temp_zp_byte2 will tell wether a platform was activated or not
;;;; Param:
;;      None
;;;; Modifies:
;;      temp_zp_byte0, 1, 2
;;      enemies_initialize_oam_address
;;      A, X, Y
;;;;Returns:
;;      temp_zp_byte2 -> 1 -> platform activated; 0 -> no platform was activated (this could happen if all moving platforms are already active)
;;;; Needs:
;;      TILE_HEIGHT
;;      AMOUNT_MOVING_PLATFORMS
;;      LENGTH_MOVING_PLATFORMS
;;      START_SPRITE_INDEX_MOVING_PLATFORM_OAM
;;      OAM_ACCESS_Y_POS
;;;;;; End Summary
.proc activate_next_moving_platform
    ;; Setting up the return value already
    lda #1 ;; already setting it to succesfully activated platform, in case we can't find one then this will be updated to 0
    sta temp_zp_byte2
    ;;

    ;; Setting up the temp zp oam address we base further calculations on
    lda #>oam
    sta enemies_initialize_oam_adress + 1
    lda #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + OAM_ACCESS_Y_POS)
    sta enemies_initialize_oam_adress
    ;;

    ;; Getting a random x-value for the first sprite of the moving platform, so that the platform is completely on screen
    jsr create_random_number ; for setting the x of the platform, given x-pos is random
    lda random_number_lb ; load in lb of random number (that's the one we use)
    check_platform_x_in_bounds: ; Loop for checking wether the x-pos of last sprite of the moving platform is still on screen
            cmp #(255 - LENGTH_MOVING_PLATFORM * TILE_HEIGHT + 1) ; this will compare if the first sprite's x-pos is > 240-3*8 (the +1 is because the carry is set on >=)
            bcc :+ ; in case the platform is on screen just go on
                ;; in case platform is currently (or partially) of screen
                sec
                sbc #TILE_HEIGHT ; Subtract 1 tile size of the x-pos and check again until it is on screen
                jmp check_platform_x_in_bounds
    :
    sta temp_zp_byte0 ; store correct x-pos (for the first sprite of the platform) into temp_zp_byte0
    ;;

    ;; Checking for an available platform
    ;; Means -> loop over all the oam (starting from enemies_initialize_oam_address (which points to the first moving platform in oam))
    ;;          check wether the platform's y-pos is off screen -> yes? found ; -> no? check the next
    ;;          if looped over all platforms and none is available, just return
    ldy #0 ; for looping the oam
    ldx #0 ; for looping over every sprite of one moving platform (in case available platform found)
    loop_check_availability:
        lda (enemies_initialize_oam_adress), y ; get the y-pos of current platform
        cmp #240 ;; at 240 the platform is off screen in y-pos
        bcs available_platform_found ; from the point that a platform's y is underneath the screen it is available
        tya ; given y is used for indexing, we will need to make it point to the next platform's first tile in oam (not the next sprite of the same platform!) to check again
        clc
        adc #(LENGTH_MOVING_PLATFORM * 4)
        bcc :+
            ; in case we overflowed -> so going back to the first part of the oam (can happen if the last moving platform's last sprite is the last sprite in oam)
            ; -> then we obviously reached all the platforms and are in a dangerous part of the oam that we shouldn't touch -> so just return (because no platform active anyway)
            lda #0
            sta temp_zp_byte2 ; setting return value to no platform was activated
            rts
        :
        tay ; y now points to the next platform's first tile in oam or points just outside of it in case the platform we just went over was the last platform
        cpy #((AMOUNT_MOVING_PLATFORMS * LENGTH_MOVING_PLATFORM) * 4) ; Here we check if y still points to a platform or if we already went over all platforms and is pointing to the next part of the oam
        bcc loop_check_availability ; in case y is smaller then the max sprite data in oam then continue checking
        lda #0
        sta temp_zp_byte2 ; setting return value to no platform was activated
        rts ; no available platforms found
    ;;

    ;; In case an available platform is found -> we can "activate" it by setting it's y-pos to 0 and x-pos to the random x-pos
    ;; Given the moving platform is made up off 3 sprites (that follow each other in the oam) -> we need to do this 3 (= LENGTH_MOVING_PLATFORM) times each time increasing/offsetting the x-pos for the tile
    ;; so this is a loop that happens 3 (= LENGTH_MOVING_PLATFORM) times
    available_platform_found:
        lda #0 ; storing the y-pos
        sta (enemies_initialize_oam_adress), y ; setting the y-pos of #0 to the current sprite of the current platform (pointed to by Y)
        iny ; incrementing y 3 times to point to the x-pos of the current sprite
        iny
        iny
        stx temp_zp_byte1 ; setting sprite offset (compared to the first sprite of the current platform) into temp_zp1
        lda temp_zp_byte0 ; getting x pos (remember the random x-pos that is in range of the screen)
        
        ;; Here we will get the correct x-pos for the sprite of the moving platform
        ;; e.g.: the second sprite will need to start 8 pixels (= TILE_HEIGHT) further from the first sprite
        ldx #0 ; iterator for adding the 8 pixels
        set_x_correct_tile:
            cpx temp_zp_byte1 ; check current iteration to the sprite we want the x-pos from
            bcs got_correct_x_offset_for_tile ; if X (being iterator for x-pos offset loop) == selected tile of the platform (held by temp_zp1) -> we now have correct x-pos for the tile of the platform
            ; no clc because carry is already clear (otherwise we would have branched)
            adc #TILE_HEIGHT ; add the 8 pixels here
            inx ; set iterator to be compared with next sprite in the loop
            jmp set_x_correct_tile
        
        ;; We now have the correct x-pos for the sprite loaded into A, so now put it in the correct place in the oam
        got_correct_x_offset_for_tile:
        sta (enemies_initialize_oam_adress), y ; storing correct x-pos
        ldx temp_zp_byte1 ; get current sprite index into X again (should already be the correct index, but keeping this line to be double sure (because branch above that compares x to temp_zp1 is set to be bigger or equal to))
        inx
        iny ; make y now point to the next sprites y-pos
        cpx #LENGTH_MOVING_PLATFORM ; if we covered the last sprite of the current moving platform, then we are done with activating the platform
        bcc available_platform_found ; if not at last tile(8x8 sprite) of current moving platform -> setup the next 8x8 tile of the moving platform
    rts
.endproc