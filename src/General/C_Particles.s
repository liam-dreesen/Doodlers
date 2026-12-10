;;;;;; Summary
;; Will initialize the sprites for the particles with appropriate palletes for the two players
;;;; Params/Returns:
;;      Nothing
;;;; Modifies:
;;      A, X, Y
;;      particles_timer
;;      oam
;;;; Needs:
;;      TOTAL_AMOUNT_PARTICLES
;;      OAM_SPRITE_INDEX_PARTICLES
;;      CHR_SPRITE_INDEX_PARTICLE_BIG
;;      CHR_SPRITE_INDEX_PARTICLE_SMALL
;;      PALLETE_PARTICLES_PLAYER_1
;;      PALLETE_PARTICLES_PLAYER_2
;;;; Calls:
;;      Nothing
;;;;;; End Summary
.proc initialize_particles
    ldx #(OAM_SPRITE_INDEX_PARTICLES * 4) ; this will point to y direction of first sprite * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
    ldy #0 ; keep track of if we need to add a big or small particle
    particle_loop:
        ; set oam pos y to correct offset
        lda #$FF ; set off screen (inactive)
        sta oam, X
        
        inx ; point to sprite chr
        cpy #0 ; 0 means big particle
        bne :+
            lda #CHR_SPRITE_INDEX_PARTICLE_BIG
            iny ; next particle in oam is gonna be small (y = 1)
            jmp :++
        :
            lda #CHR_SPRITE_INDEX_PARTICLE_SMALL
            ldy #0 ; next particle in oam is gonna be big (y = 0)
        :
        sta oam, X ; storing correct sprite chr

        inx ; point to pallete
        ; set pallete correctly
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4) ; if current particle belong to the first half then it will be of first player (example: 4 per player, means 8 total -> first 4 are for player 1)
        bcs second_player_particles ; loading a different pallete based on what player the particles are loading for
            lda #PALLETE_PARTICLES_PLAYER_1
            jmp store_pallete
        second_player_particles:
            lda #PALLETE_PARTICLES_PLAYER_2
        store_pallete:
        sta oam, X

        inx
        inx
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES) * 4) ; check that we are not going beyond allowed amount of particles 
        bcc particle_loop
    lda #TOTAL_TIME_PARTICLES_ON_SCREEN ; setting them up to not update ; timer gets reset whenever a player spawns particles
    sta particles_timer ; setup the timer for particles on screen (goes from 0 and gets incremented), in case it is >= then TOTAL_TIME_PARTICLES_ON_SCREEN then they will be hidden
    rts
.endproc

;;;;;; Summary:
;; Spawn the particles at the position specified by temp_zp0 and 1
;; Also reset the timer for the amount of time the particles should be on screen
;;;; Params:
;;      temp_zp_byte0 = player y position on collision
;;      temp_zp_byte1 = player x position on collision
;;      Y = current player ( 0 -> player 1, 1 -> player 2)
;;;; Returns:
;;      Nothing
;;;; Modifies:
;;      A, X
;;      temp_zp_byte0 and 1
;;      particles_timer
;;      oam
;;;; Needs:
;;      Y
;;      TILE_HEIGHT
;;      TOTAL_AMOUNT_PARTICLES
;;      OAM_SPRITE_INDEX_PARTICLES
;;      TOTAL_AMOUNT_PARTICLES
;;;; Calls:
;;      nothing
;;;;;; End Summary
.proc spawn_particles
    cpy #0 ; check what player we are dealing with
    beq :+
        ; in case second player -> spawn from the second half of all particles
        ldx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4) ; this will point to y direction of first sprite * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
        jmp particle_loop
    :
        ; in case first player -> spawn from first half of all particles
        ldx #(OAM_SPRITE_INDEX_PARTICLES * 4)
    particle_loop:
        ; set oam pos y to correct offset
        lda temp_zp_byte0 ; player y pos
        clc
        adc #TILE_HEIGHT ; adding 8 pixels to make it be at the bottom position of the player
        sta oam, X ; setting to y pos sprite
        inx
        inx

        inx ; pointing to x position sprite
        ; set oam pos x to correct offset
        lda temp_zp_byte1 ; getting player x pos
        sta oam, X

        inx ; pointing back to y position but now of next sprite
        cpy #0 ; checking again what player we are dealing with
        beq :+
            ; in case second player -> we need to stop at last sprite that is part of all the particles
            cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES) * 4)
            jmp :++
        :
            ; in case first player -> we need to stop at last sprite of the first half of all particles
            cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4)
        :
        bcc particle_loop
    lda #0 ; resetting the particle timer (goes from 0 till TOTAL_TIME_PARTICLES_ON_SCREEN)
    sta particles_timer
    rts
.endproc

;;;;;; Summary:
;; Update the position of the particles on screen and the timer for how long they should be on screen
;;;; Params/Returns:
;;      nothing
;;;; Modifies:
;;      A, X, Y
;;      temp_zp_byte0
;;      particles_timer
;;      oam
;;;; Needs:
;;      particles_timer
;;      PARTICLE_SPEED
;;      TOTAL_TIME_PARTICLES_ON_SCREEN
;;;; Calls:
;;      hide_particles
;;      create_random_number
;;;;;; End Summary
.proc update_particles
    lda particles_timer ; (going from 0 till #TOTAL_TIME_PARTICLES_ON_SCREEN)
    cmp #TOTAL_TIME_PARTICLES_ON_SCREEN
    bcc :+
        ; return if particles timer is bigger or equal to #TOTAL_TIME_PARTICLES_ON_SCREEN
        jsr hide_particles
        rts
    :
    ; when smaller then allowed time:
    inc particles_timer
    ldx #(OAM_SPRITE_INDEX_PARTICLES * 4) ; this will point to y direction of first sprite * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
    ldy #0 ; wether current one is big or small particle
    particle_loop:
        ; set oam pos y to correct offset
        jsr create_random_number ; random number for the random falling speed of each particle
        lda random_number_hb
        bpl :+ ; give it 50% that is why checking on the sign
            lda #(PARTICLES_SPEED_FALLING - 1) ; this case it is a pixel per frame less speed
            sta temp_zp_byte0
            jmp :++
        :
            lda #PARTICLES_SPEED_FALLING ; this case is full falling down speed
            sta temp_zp_byte0
        :
        lda oam, X ; load the current y pos
        clc
        adc temp_zp_byte0 ; add speed decided by random
        bcc :+ ; check if at end screen (no need to go and overflow (appear back at the top))
            lda #$FF ; set off screen
        :
        sta oam, X ; update y pos particle

        inx
        inx

        inx ; point to X pos particle
        ; set oam pos x to correct offset
        lda oam, X ; get the X position
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4) ; check what player we are dealing with (same logic as in initialize_particles)
        bcs second_player_particles
            ; in case we deal with first player particles
            cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 4) * 4) ; compare if the particles are of the first half of the players particles
            bcc subtract_speed ; subtract speed of the first half
                jmp add_speed ; add speed of the second half
        second_player_particles:
            ; in case we deal with second player particles
            cpx #((OAM_SPRITE_INDEX_PARTICLES + 3 * TOTAL_AMOUNT_PARTICLES / (TOTAL_AMOUNT_PARTICLES / 2)) * 4) ; compare if the particles are of the first half of the players particles
            bcc subtract_speed ; subtract speed of the first half ; add speed of the second half
        add_speed:
            ; in case the current particle is part of the first half of particles: increase the X pos
            cpy #0 ; big particle y == 0, small particle y == 1
            bne :+
                ; in case big particle
                iny ; set y to point to small next (same as in initialize_particles)
                clc
                adc #PARTICLES_SPEED_BIG
                jmp :++
            :
                ; in case small particles
                ldy #0 ; set y to point to big next (same as in initialize_particles)
                clc
                adc #PARTICLES_SPEED_SMALL
            :
            cmp #($FF - $06) ; check if at end screen (no need to go and overflow and reappear at the left off the screen) ; subtracting $06 so it would slide down the wall visually more naturally
            bcc :+
                lda #($FF - $06)
            :
            jmp end_A_loading
        subtract_speed:
            ; else in case the current particle is part of the second half of particles: decrease the X pos
            cpy #0 ; y == 0 -> big, y == 1 -> small
            bne :+
                ; in case big particle
                iny ; point to small particle next (same as in initialize_particles)
                sec
                sbc #PARTICLES_SPEED_BIG
                jmp :++
            :
                ; in case small particle
                ldy #0 ; point to big particle next (same as in initialize_particles)
                sec
                sbc #PARTICLES_SPEED_SMALL
            :
            bcs end_A_loading ; check if not overflowed
                ; in case went from 0 -> 255 (carry clear)
                lda #0 ; make it slide down the wall by clamping its x pos to 0
        end_A_loading:
        sta oam, X ; store in X-pos particle
        inx
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES) * 4) ; check not going beyond last sprite of last particle of all particles
        bcc particle_loop
    rts
.endproc

;;;;;; Summary
;; will put the particles off screen (when the timer ran out)
;;;;; Params/Returns:
;;      Nothing
;;;;; Modifies:
;;      A, X
;;      oam
;;;;; Needs:
;;      OAM_SPRITE_INDEX_PARTICLES
;;      TOTAL_AMOUNT_PARTICLES
;;;;; calls:
;;      nothing
;;;;;; End Summary
.proc hide_particles
    ldx #(OAM_SPRITE_INDEX_PARTICLES * 4) ; this will point to y direction of first sprite * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
    particle_loop:
        ; set oam pos y to $FF
        lda #$FF
        sta oam, X
        inx
        inx
        inx
        inx
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES) * 4)
        bcc particle_loop
    rts
.endproc