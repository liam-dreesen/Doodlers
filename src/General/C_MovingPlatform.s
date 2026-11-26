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

MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS = 16 ; (in pixels) ; min distance is exclusive (so as soon as the distance reaches MIN_DISTANCE_BETWEEN... + 1 a moving platform can be added)
MIN_SCORE_MOVING_PLATFORMS_APPEAR_HB = 1 ; high byte of min score for moving platform to appear
;;;;

;;;;;; Summary:
;; Function that will initialize the sprites of the moving platform from the chr into "oam" in working ram
;; Changing the sprite and palette of the oam starting from START_SPRITE_INDEX_MOVING_PLATFORM_OAM in the oam
;; This will set up AMOUNT_MOVING_PLATFORMS amount of moving platforms in oam to be used in game
;; Keeping their position off screen
;;;; Param:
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
            sta oam, Y ; the -1 will cause it to 
            iny ; y will now point to the palette of the sprite in oam
            lda #PALETTE_MOVING_PLATFORM
            sta oam, Y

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
    ldy #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + OAM_ACCESS_Y_POS) ; for looping the oam ; y starts at the first sprite index of the first moving platforms
    ldx #0 ; for looping over every sprite of one moving platform (in case available platform found)
    loop_check_availability:
        lda oam, y ; get the y-pos of current platform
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
        ;; the second term in the sum underneath is just the offset Y got at the start
        cpy #(((AMOUNT_MOVING_PLATFORMS * LENGTH_MOVING_PLATFORM) * 4) + (START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + OAM_ACCESS_Y_POS)) ; Here we check if y still points to a platform or if we already went over all platforms and is pointing to the next part of the oam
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
        sta lowest_y_pos_moving_platforms ; already store it in this zp byte (needed for checking if distance between moving platforms is high enough to spawn another one)
        sta oam, y ; setting the y-pos of #0 to the current sprite of the current platform (pointed to by Y)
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
        sta oam, y ; storing correct x-pos
        ldx temp_zp_byte1 ; get current sprite index into X again (should already be the correct index, but keeping this line to be double sure (because branch above that compares x to temp_zp1 is set to be bigger or equal to))
        inx
        iny ; make y now point to the next sprites y-pos
        cpx #LENGTH_MOVING_PLATFORM ; if we covered the last sprite of the current moving platform, then we are done with activating the platform
        bcc available_platform_found ; if not at last tile(8x8 sprite) of current moving platform -> setup the next 8x8 tile of the moving platform
    rts
.endproc

;;;;;; Summary:
;; Function that will preform checks to see wether we should add a new moving platform
;; The checks are the following: 1. random (decided by macro WEIGHT_MOVING_PLATFORM (see C_Macros.s))
;;                               2. distance between moving platforms (decided by macro MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS (see C_Macros.s))
;;                               3. min hb value of the score required for moving platforms to spawn (decided by macro MIN_SCORE_MOVING_PLATFORMS_APPEAR_HB (see C_Macros.s))
;; If not returned after any of those checks (return in case one check is invalid) -> then add a new random platform (of course if one in the oam is available) by "calling activate_next_moving_platform"
;;;; Param:
;;      None
;;;; Modifies (this function alone):
;;      A
;;;; Modifies (with all called functions):
;;      temp_zp_byte0, 1, 2
;;      A, X, Y
;;;; Returns:
;;      Nothing
;;;; Called functions within:
;;      create_random_number
;;      activate_next_moving_platform
;;;; Needs:
;;      lowest_y_pos_moving_platforms (at startup set to MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS (see C_StartFunctions.s -> intialize_specific_RAM_start_values))
;;      score
;;      MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS
;;      MIN_SCORE_MOVING_PLATFORMS_APPEAR_HB
;;
;;      Called functions needs:
;;          TILE_HEIGHT
;;          AMOUNT_MOVING_PLATFORMS
;;          LENGTH_MOVING_PLATFORM
;;          START_SPRITE_INDEX_MOVING_PLATFORM_OAM
;;          OAM_ACCESS_Y_POS
;;;; EXTRA:
;;      Needs to be called each frame only once
;;;;;; End Summary
.proc randomly_add_moving_platform
    jsr create_random_number
    lda random_number_hb ; choosing the high byte, cuz we can
    sec ; set carry before subtraction
    sbc #WEIGHT_MOVING_PLATFORM ; applying weight here (if overflowed to negative -> random allows adding moving platform)
    bcc :+
        ; in case random says no moving platform -> return
        rts
    :
    ; in case random allows for moving platform to be added, we go on

    ;; We still need to check the minimum distance between platforms and the minimum score for spawning platforms
    lda lowest_y_pos_moving_platforms
    sec ; set carry before subtraction
    sbc #MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS ; min distance is exclusive
    bcs :+ ; overflow to negative means the distance between is not yet big enough -> return
        ; in case the distance between last moving platform and current possibly added moving platform is lower then MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS
        rts
    :

    lda score + 1 ; get the high byte of the current score
    sec ; set carry before subtraction
    sbc #(MIN_SCORE_MOVING_PLATFORMS_APPEAR_HB + 1) ; +1 here because we want the moving platform to appear when score hb reaches the macros value (subtracting zero with zero doesn't set the carry)
    bcs :+ ; overflow to negative means the current hb of the score is smaller then the hb of the score that is minimally needed for adding a moving platform
        ; in case score is no big enough
        rts
    :
    ; we are now able to add a moving platform after going through these checks
    ;;
    jsr activate_next_moving_platform
    rts
.endproc

;;;;;; Summary:
;; Function that will visually scroll down every moving platform with the nametable
;; And update the lowest_y_pos_moving_platforms, for the min distance between moving platforms checking
;;;; Param:
;;      temp_zp_byte2: distance scrolled since last frame
;;;; Modifies (this function alone):
;;      A, X
;;;; Returns:
;;      Nothing
;;;; Called functions within:
;;      None
;;;; Needs:
;;      param (see above)
;;      lowest_y_pos_moving_platforms (at startup set to MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS (see C_StartFunctions.s -> intialize_specific_RAM_start_values))
;;      MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS
;;      START_SPRITE_INDEX_MOVING_PLATFORM_OAM
;;      AMOUNT_MOVING_PLATFORMS
;;      LENGTH_MOVING_PLATFORM
;;;; EXTRA:
;;      Needs to be called when nametable scroll decrements (by player is visually jumping higher then it did before)
;;;;;; End Summary
.proc scroll_moving_platforms
    ;;; function is called when scroll is decremented, meaning all moving platforms should move up by one pixel (if not already at y-pos ff)
    ;; decrementing the lowest_y_pos_moving_platforms
    lda lowest_y_pos_moving_platforms ; updating this zp byte (for the checks when adding new moving platform)
    clc ; clear carry before addition
    adc temp_zp_byte2 ; parameter -> distance scrolled since last frame
    bcc :+
        ; in case the adc made it overflow and lowest_y_pos_moving_platforms from $ff -> $00 -> set it too the highest value in which the distance is big enough for a new platform to be added (= MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS + 1)
        lda #(MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS + 1)
    :
    sta lowest_y_pos_moving_platforms
    ;;

    ;; scrolling through all the platforms of the oam their y pos and decrementing it in case not already == $ff (going through oam instead of keeping copy has been a choice to reduce zp/bss memory usage with minimal extra cycles used)
    ldx #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4) ; x will be the iterator here (starting where the first moving platform starts in oam) ; *4 because each entry in oam is 4 bytes long
    go_over_moving_platform_y_pos_oam:
        lda oam, X ; getting the current sprite of a platform y-pos in A
        cmp #$FF ; seeing if y-pos is already equal to unactive platform (#$ff) -> in that case just skip that platform
        beq :++ ; if already all the way down, just skip this platform and move on to the next
            ; already have last y-pos in A
            clc ; clear carry before addition
            adc temp_zp_byte2 ; adding the distance scrolled since last frame
            bcc :+
                ; in case overflowing from $ff to $00 -> we will need to set the y-pos to $ff
                lda #$FF
            :
            sta oam, X ; setting the correct y value into the oam position of that sprite
        :

        inx ; 4 times incrementing x because the next moving platforms y-pos is 4 bytes further
        inx ; yes doing inx 4 times is the shortest way of adding 4 to X
        inx
        inx
        cpx #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + LENGTH_MOVING_PLATFORM * AMOUNT_MOVING_PLATFORMS * 4) ; the * 4 because each of those moving platforms is 4 bytes long
        bcc go_over_moving_platform_y_pos_oam ; in case X is not yet at the last sprite of the last platform, then keep on looping
    rts
.endproc
