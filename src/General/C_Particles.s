
.proc initialize_particles
    ldx #(OAM_SPRITE_INDEX_PARTICLES * 4) ; this will point to y direction of first sprite * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
    ldy #0
    particle_loop:
        ; set oam pos y to correct offset
        lda #$FF
        sta oam, X
        
        inx
        cpy #0
        bne :+
            lda #CHR_SPRITE_INDEX_PARTICLE_BIG
            iny
            jmp :++
        :
            lda #CHR_SPRITE_INDEX_PARTICLE_SMALL
            ldy #0
        :
        sta oam, X

        inx
        ; set pallete correctly
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4)
        bcs second_player_particles
            lda #PALLETE_PARTICLES_PLAYER_1
            jmp store_pallete
        second_player_particles:
            lda #PALLETE_PARTICLES_PLAYER_2
        store_pallete:
        sta oam, X

        inx
        inx
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES) * 4)
        bcc particle_loop
    lda #TOTAL_TIME_PARTICLES_ON_SCREEN
    sta particles_timer
    rts
.endproc

;;;;;; Summary:
;;
;;;; Params:
;;      temp_zp_byte0 = player y position on collision
;;      temp_zp_byte1 = player x position on collision
;;      Y = current player ( 0 -> player 1, 1 -> player 2)
;;;; Needs:
;;      CHR_SPRITE_INDEX_PARTICLE_BIG
;;      CHR_SPRITE_INDEX_PARTICLE_SMALL
;;      OAM_SPRITE_INDEX_PARTICLES
;;      OFFSET_PLAYER_BIG_PARTICLE
;;      OFFSET_PLAYER_SMALL_PARTICLE
;;      TOTAL_AMOUNT_PARTICLES
;;;;;; End Summary
.proc spawn_particles
    cpy #0
    beq :+
        ldx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4) ; this will point to y direction of first sprite * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
        jmp particle_loop
    :
        ldx #(OAM_SPRITE_INDEX_PARTICLES * 4)
    particle_loop:
        ; set oam pos y to correct offset
        lda temp_zp_byte0
        clc
        adc #TILE_HEIGHT ; adding 8 pixels to make it be at the bottom position of the player
        sta oam, X
        inx
        inx

        inx
        ; set oam pos x to correct offset
        lda temp_zp_byte1
        sta oam, X

        inx
        cpy #0
        beq :+
            cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES) * 4)
            jmp :++
        :
            cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4)
        :
        bcc particle_loop
    lda #0
    sta particles_timer
    rts
.endproc

;;;;;; Summary:
;;
;;;; Needs:
;;      particles_timer
;;      PARTICLE_SPEED
;;      TOTAL_TIME_PARTICLES_ON_SCREEN
;;      
;;;;;; End Summary
.proc update_particles
    lda particles_timer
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
        jsr create_random_number
        lda random_number_hb
        bpl :+
            lda #(PARTICLES_SPEED_FALLING - 1)
            sta temp_zp_byte0
            jmp :++
        :
            lda #PARTICLES_SPEED_FALLING
            sta temp_zp_byte0
        :
        lda oam, X
        clc
        adc temp_zp_byte0
        bcc :+ ; check if at end screen (no need to go and overflow)
            lda #$FF
        :
        sta oam, x

        inx
        inx

        inx
        ; set oam pos x to correct offset
        lda oam, X
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 2) * 4)
        bcs second_player_particles
            ; in case we deal with first player particles
            cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES / 4) * 4)
            bcc subtract_speed
                jmp add_speed
        second_player_particles:
            ; in case we deal with second player particles
            cpx #((OAM_SPRITE_INDEX_PARTICLES + 3 * TOTAL_AMOUNT_PARTICLES / (TOTAL_AMOUNT_PARTICLES / 2)) * 4)
            bcc subtract_speed
        add_speed:
            ; in case the current particle is part of the first half of particles: increase the X pos
            cpy #0
            bne :+
                iny
                clc
                adc #PARTICLES_SPEED_BIG
                jmp :++
            :
                ldy #0
                clc
                adc #PARTICLES_SPEED_SMALL
            :
            cmp #($FF - $06) ; check if at end screen (no need to go and overflow)
            bcc :+
                lda #($FF - $06)
            :
            jmp end_A_loading
        subtract_speed:
            ; else in case the current particle is part of the second half of particles: decrease the X pos
            cpy #0
            bne :+
                iny
                sec
                sbc #PARTICLES_SPEED_BIG
                jmp :++
            :
                ldy #0
                sec
                sbc #PARTICLES_SPEED_SMALL
            :
            bcs end_A_loading ; check if at end screen (no need to go and overflow)
                lda #0
        end_A_loading:
        sta oam, X
        inx
        cpx #((OAM_SPRITE_INDEX_PARTICLES + TOTAL_AMOUNT_PARTICLES) * 4)
        bcc particle_loop
    rts
.endproc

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