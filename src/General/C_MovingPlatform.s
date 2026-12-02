;*****************************************************************
; Moving Platform
;*****************************************************************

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
;;      temp_zp_byte2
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

;;;;;; Summary:
;; Function that randomizes the direction in which a moving platform moves upon activation
;; This direction information is held by: moving_platforms_x_move_direction (2 bytes long, supporting 16 moving platforms total)
;; setting a bit to 1 -> platform at that index moves to the right
;; setting a bit to 0 -> platform at that index moves to the left
;; Needs to be called at start of game play loop
;;;; Params:
;;      None
;;;; Returns:
;;      Nothing
;;;; Modifies:
;;      moving_platforms_x_move_direction (2 bytes long)
;;      A
;;;; Needs:
;;      Nothing
;;;; Functions called:
;;      None
;;;;;; End Summary
.proc randomize_moving_platforms_x_direction
    ; not calling create_random_number, because the random number has just been intialized (and it also doesn't really matter that it overlaps with another function that uses random)
    lda random_number_lb
    sta moving_platforms_x_move_direction
    lda random_number_hb
    sta moving_platforms_x_move_direction + 1
    rts
.endproc

;;;;;; Summary:
;; Called every frame
;; Function that will update the X-pos of a moving platform (every frame)
;; currently only a minimum speed of 1 pixel a frame
;;;; Params:
;;      None
;;;; Returns:
;;      Nothing
;;;; Modifies:
;;      temp_zp_byte1 (keeps track of what sprite of the moving platform we are modifying)
;;      temp_zp_byte0 (called function)
;;      moving_platforms_x_move_direction (2 bytes long)
;;      A, X, Y
;;;; Called functions modifies:
;;      temp_zp_byte0 (by: offset_moving_platform_by_speed)
;;;; Needs:
;;      moving_platforms_x_move_direction (2 bytes long)
;;      bitmask
;;      START_SPRITE_INDEX_MOVING_PLATFORM_OAM
;;      LINEAR_X_SPEED_MOVING_PLATFORM
;;      LENGTH_MOVING_PLATFORM
;;      ;; Called funtions needs ;;:
;;              nothing more
;;;; Functions called:
;;      get_moving_platform_x_direction
;;      set_moving_platform_x_direction
;;      offset_moving_platform_by_speed
;;;;;; end Summary:
.proc update_x_pos_moving_platforms
    ;; scrolling through all the platforms of the oam their x-pos, then adding or subtracting speed to it
    ldx #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4) ; x will be the iterator here (starting where the first moving platform starts in oam) ; *4 because each entry in oam is 4 bytes long
    ; x currently points to y-pos
    ldy #0 ; y is keeping track of which platform we need the direction inside moving_platforms_x_move_direction off
    lda #0
    sta temp_zp_byte1 ; temp_zp_byte1 keeps track of which sprite off the moving platform we are moving (0, LENGTH_MOVING_PLATFORM-1)
    go_over_moving_platform_x_pos_oam:
        ;; First check if platform is even active y-pos != #$FF
        ;; in case it is not active -> no need to update X-pos
        lda oam, x
        inx
        inx
        inx ; X now points to X-pos of current sprite of the current moving platform
        cmp #240 ; seeing if y-pos >= 240 (bottom of screen)
        bcs continue_loop ; in case it is bigger or equal to 240 -> then we can skip this sprite
        ;;

        ;; option 1: going to the right
            ; add speed to x-pos
            ; check if not overflowed back to #$00
            ; in that case change direction + call offset_platform_in_x_pos with parameter 2*speed to get it to bounce
            ; go over loop again

        ;; option 2: going to the left
            ; subtract speed off x-pos
            ; check if not overflowed back to #$FF
            ; in that case change direction + call offset_platform_in_x_pos with parameter 2*speed to get it to bounce
            ; go over loop again

        jsr get_moving_platform_x_direction ; param: reg Y = platform index, returns: reg A = direction (0 = left, other = right)
        cmp #0
        beq left_direction_moving_platform
        
        ;; option 1: going to the right
        lda oam, X ; getting the current sprite of a platform x-pos in A
        clc ; clearing carry before addition
        adc #LINEAR_X_SPEED_MOVING_PLATFORM ; moving platform to the right with speed
        php ; before branch check we store it so the offset works
        sta oam, X ; storing it so the offset of platforms work
        plp
        bcs overflow_happened ; if overflow to #$00 occured (carry gets set)
            ; in case no overflow to #$00 occured
            ;sta oam, x
            jmp continue_loop

        ;; option 2: going to the left
        left_direction_moving_platform:
        lda oam, X ; getting the current sprite of a platform x-pos in A
        sec ; setting carry before subtraction
        sbc #LINEAR_X_SPEED_MOVING_PLATFORM ; moving platform to the left with speed
        bcc overflow_happened ; if overflow to #$FF occured (carry gets cleared)
            ; in case no overflow to #$FF occured
            sta oam, x
            jmp continue_loop
        
        overflow_happened:
            ;;; in case overflow back to #$FF or #$00 occured:
            ;;; we need to change direction
            ;;; offset entire platform by LINEAR_X_SPEED_MOVING_PLATFORM
            ;;; continue with our loop
            
            ; changing direction:
            jsr reverse_moving_platform_x_direction ; param: reg Y (current platform)
            ; offset entire platform by speed:
            jsr offset_moving_platform_by_speed ; param: reg Y (current platform)
            ; now that the direction is updated and the platform is in it's correct place again -> continue with loop
            ;; note that offset_moving_platform_by_speed will make reg X point to the oam x-pos data of the last sprite of the current moving platform
            ;; this is to not loop over the same sprites that have just been offset again
            lda #(LENGTH_MOVING_PLATFORM - 1)
            sta temp_zp_byte1 ; tell it we handled the last sprite of the current moving platform and are ready to move to the next moving platform


        continue_loop:
        inc temp_zp_byte1 ; say we are now modifying the next sprite of the current moving platform
        lda temp_zp_byte1
        cmp #LENGTH_MOVING_PLATFORM
        bcc :+ ; just continue if smaller then amount sprites in moving platform (carry clear in that case)
            ; in case we just went over the last sprite
            iny ; set to move to next platform (needed for finding its moving direction and correctly offsetting a platform in case of bouncing to wall)
            lda #0
            sta temp_zp_byte1 ; set to first sprite of (next) moving platform
        :
        inx ; incrementing x to point to next sprites y-pos
        cpx #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + LENGTH_MOVING_PLATFORM * AMOUNT_MOVING_PLATFORMS * 4) ; the * 4 because each of those moving platforms is 4 bytes long
        bcc go_over_moving_platform_x_pos_oam ; in case X is not yet at the last sprite of the last platform, then keep on looping
    rts
.endproc

;;;;;; Summary:
;; Used by update_x_pos_moving_platforms
;; Function to get x-movement-direction of a certain moving platform specified by parameter register Y (0-15)
;;;; Params:
;;      reg Y: platform index (0-15)
;;;; Returns:
;;      reg A: movement direction (0 = left, other = right)
;;;; Modifies:
;;      A
;;;; Needs:
;;      moving_platforms_x_move_direction
;;      bitmask
;;;; Functions called:
;;      None
;;;;;; End Summary
.proc get_moving_platform_x_direction
    cpy #8 ; -> if Y >= 8 then we need to check the second byte of moving_platforms_x_move_direction (we need to check because 16 moving platforms are allowed max)
    bcc :+ ; in case carry clear (Y < 8) -> check first byte of moving_platforms_x_move_direction
        ; in case Y >= 8 -> checking second byte of moving_platforms_x_move_direction
        lda bitmask - 7, Y ; turning Y (between 0 and 7) into a position for a byte (e.g.: 00100000 for Y = 5 (sixth position)) (-7 because Y has a 7 offset for the bitmask)
        and moving_platforms_x_move_direction + 1 ; +1 because again Y is bigger then 7
        rts
    :
        ; in case Y < 8
        lda bitmask, Y ; turning Y (between 0 and 7) into a position for a byte (e.g.: 00100000 for Y = 5 (sixth position))
        and moving_platforms_x_move_direction ; getting the current moving platforms direction (1=right, 0=left)
        rts
.endproc

;;;;;; Summary:
;; Used by update_x_pos_moving_platforms
;; Function to reverse (0 <-> 1) x-movement-direction of a certain moving platform specified by parameter register Y (0-15)
;;;; Params:
;;      reg Y: platform index (0-15)
;;;; Returns:
;;      Nothing
;;;; Modifies:
;;      A
;;; Needs:
;;      moving_platforms_x_move_direction
;;      bitmask
;;;; Functions called:
;;      None
;;;;;; End Summary
.proc reverse_moving_platform_x_direction
    cpy #8 ; -> if Y >= 8 then we need to check the second byte of moving_platforms_x_move_direction (we need to check because 16 moving platforms are allowed max)
    bcc :+ ; in case carry clear (Y < 8) -> check first byte of moving_platforms_x_move_direction
        ; in case Y >= 8 -> checking second byte of moving_platforms_x_move_direction
        lda bitmask - 7, Y ; turning Y (between 0 and 7) into a position for a byte (e.g.: 00100000 for Y = 5 (sixth position)) (-7 because Y has a 7 offset for the bitmask)
        eor moving_platforms_x_move_direction + 1 ; +1 because again Y is bigger then 7 ; eor with a bitmap will bit flip
        sta moving_platforms_x_move_direction + 1
        rts
    :
        ; in case Y < 8
        lda bitmask, Y ; turning Y (between 0 and 7) into a position for a byte (e.g.: 00100000 for Y = 5 (sixth position))
        eor moving_platforms_x_move_direction ; getting the current moving platforms direction (1=right, 0=left) ; eor with a bitmap will bit flip
        sta moving_platforms_x_move_direction
        rts
.endproc

;;;;;; Summary:
;; Used by update_x_pos_moving_platforms
;; Function to offset an entire platform (indexed by reg Y (param)) with LINEAR_X_SPEED_MOVING_PLATFORM in its direction held by: moving_platforms_x_move_direction (2 bytes)
;;;; Params:
;;      reg Y: platform index (0-15)
;;      reg X: pointing to oam x-pos data of the sprite that caused the overflow (going right -> last sprite, going left -> first sprite)
;;;; Returns:
;;      reg X: points to oam x-pos data of last sprite of the current platform indexed by Y-reg (so the last sprite that has been offset by this function)
;;;; Modifies:
;;      temp_zp_byte0
;;      A
;;      X (in case of going left (see return)) (stays unmodified in case of going right)
;;;; Needs:
;;      moving_platforms_x_move_direction
;;      bitmask
;;      LINEAR_X_SPEED_MOVING_PLATFORM
;;      LENGTH_MOVING_PLATFORM
;;;; Functions called:
;;      get_moving_platform_x_direction
;;;;;; End Summary
.proc offset_moving_platform_by_speed

    jsr get_moving_platform_x_direction
    sta temp_zp_byte0 ; temp_zp0 now holds the direction 0=left, other=right
    tya ; still need y afterwards
    pha
    txa
    pha ; pushing X, needed as index for the oam in update_x_pos_moving_platforms, to stack

    ldy #0 ; temp_zp_byte0 will be iterator over LENGTH_MOVING_PLATFORM
    moving_platform_sprite_loop:
        lda temp_zp_byte0 ; get direction
        beq direction_left
            ; in case direction == right
            lda oam, X ; load the current X-pos of the sprite
            clc ; clear carry before addition
            adc #LINEAR_X_SPEED_MOVING_PLATFORM ; adding speed to it
            sta oam, X ; storing it to x-pos of current sprite
            ;; incrementing X because the first sprite of the moving platform causes the overflow (so iterating forwards)
            pla ; pulling previous X reg off stack (pointing to x-pos of sprite when entered in loop)
            txa ; to now putting the current x-pos of sprite we are using now to stack 
            ; we need to do this so when it exits the function it will skip the other sprites of the moving platform that have already been offset
            ; this happens before incrementing X, so we return pointer to x-pos in oam data of last offset sprite
            pha
            inx
            inx
            inx
            inx
            jmp after_offsetting_x_pos ; go to iterating over loop
        direction_left:
            lda oam, X ; load the current X-pos of the sprite
            sec ; set carry before subtraction
            sbc #LINEAR_X_SPEED_MOVING_PLATFORM ; subtracting speed off it
            sta oam, X ; storing it to x-pos of current sprite
            ;; decrementing X because the last sprite of the moving platforms causes the overflow (so iterating backwards)
            dex ; decrementing X 4 times to point to the previous sprite of the moving platform
            dex
            dex
            dex

        after_offsetting_x_pos:
        ;; We will go over the loop as many times as in LENGHT_MVING_PLATFORM so we cover all the sprites of the moving platform
        iny
        cpy #LENGTH_MOVING_PLATFORM
        bcc moving_platform_sprite_loop ; carry set if Y >= length of moving platform

    pla
    tax ; restoring X, needed as index for the oam in update_x_pos_moving_platforms, from stack
    pla
    tay ; retoring Y, current moving platform index
    rts
.endproc

;;;;;; Summary:
;; Function to be called within get_player_collision
;; Will check collision with moving platform
;;;; Param:
;;      current_player_logic
;;;; Returns:
;;      C -> set if collision ocurred, cleared if no collision ocurred in the frame
;;;; Modifies:
;;      temp_zp_byte0
;;      A, X, Y
;;;; Called functions:
;;      None
;;;; Needs:
;;      current_player_logic
;;      START_SPRITE_INDEX_MOVING_PLATFORM_OAM
;;      PLAYER_HEIGHT
;;      LENGTH_MOVING_PLATFORM
;;      TILE_HEIGHT
;;      PLAYER_WIDTH
;;      AMOUNT_MOVING_PLATFORMS
;;;; Extra:
;;      Only to be called from within get_player_collision
;;;;;; End Summary
.proc collided_with_moving_platform
    ldx current_player_logic ; sets the current player offset for use in players_y and x to do lda players_y, X
    ldy #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4) ; iterator for moving platform
    platforms_loop:
        lda oam, Y
        cmp #240
        bcc :+
            ; in case platform Y is off screen (>= 240)
            jmp end_platforms_loop
        :
        sec 
        sbc #PLAYER_HEIGHT ; subtracting player height to collide with bottom player, given players_y is the top of the players
        bcs :+
            ; carry clear in case of overflow
            jmp end_platforms_loop
        :
        sta temp_zp_byte0 ; platform y
        lda players_y, X
        cmp temp_zp_byte0
        bcc end_platforms_loop
            ; in case player is below platform (player y >= platform y)
            sec
            sbc temp_zp_byte0 ; player y - platform y to get distance between player bottom and platform top
            cmp #(TILE_HEIGHT + 1)
            bcs end_platforms_loop ; in case previous distance between > height platform
                ; in case player was above platform previous frame (previous player y < platform y)
                ; here we have collision if the platform were to be an entire row
                ; so we still need to check the x pos of the player to the moving platform
                iny ; get y to point to left x of platform
                iny
                iny
                lda oam, Y ; get x pos moving platform that is collideable (based on y pos)
                sta temp_zp_byte0 ; store x pos of moving platform into temp_zp0
                cmp players_x, X ; compare to player_x
                bcs :+ ; carry set if player x <= moving platform x
                    ; case: platform left of player
                    lda players_x, X ; load player_x into A
                    sec
                    sbc temp_zp_byte0 ; subtract platform x stored in temp_zp_byte0
                    cmp #(LENGTH_MOVING_PLATFORM * TILE_HEIGHT + 1) ; compare to platform width when the platform is to the left (+1 because we need <=)
                    bcc collision ; branch to collision if x difference is less than the platform's width
                    jmp no_collision ; otherwise jump to no collision
                :
                    ; case: platform right of player
                    sec
                    sbc players_x, X ; subtract player_x from platform x
                    cmp #(PLAYER_WIDTH + 1) ; compare to player width when the platform is to the right
                    bcs no_collision ; branch to no collision if x difference is greater than the player's width
                collision:
                    ; in case of colliding
                    sec ; set return value to collided
                    rts
                no_collision:
                    dey ; point back to y pos moving platform
                    dey
                    dey
        
        end_platforms_loop:
            tya
            clc
            adc #(4 * LENGTH_MOVING_PLATFORM) ; go to next platforms first sprite y pos
            tay
            cpy #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + LENGTH_MOVING_PLATFORM * AMOUNT_MOVING_PLATFORMS * 4 - (LENGTH_MOVING_PLATFORM - 1) * 4) ; compares to the sprite index just after the first sprite of the last moving platform
            bcc platforms_loop

        ; end_player_loop:
        ;     lda game_info
        ;     and #%00000100 ; get the game mode out of game_info -> A == 0 in single player
        ;     bne :+
        ;         ; in case single player
        ;         clc ; set return value to not collided
        ;         rts
        ;     :
        ;     inx
        ;     cpx #2
        ;     bcc player_loop ; in case X < 2

    clc ; set return value to not collided
    rts
.endproc
