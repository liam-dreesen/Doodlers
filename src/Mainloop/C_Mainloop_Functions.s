;*****************************************************************
; Functions
;*****************************************************************

.proc update_player
    lda player_y
    cmp #224 ; compare to see if player reaches the bottom of the screen
    beq reverse_vel_y_dir ; if yes, reverse negative sign
    
    lda player_y
    cmp #0 ; compare to middle of the screen
    beq reverse_vel_y_dir ; stop y velocity if reached middle of the screen
    
    jmp continue

reverse_vel_y_dir: ; set y velocity negative sign using carry
    lda player_vel_y
    eor #%10000000
    sta player_vel_y

continue:
    jsr update_player_vel_y

    ; update the player sprite after all calculations are done
	jsr update_player_sprite

    rts
.endproc

.proc update_player_vel_y
    lda player_vel_y ; load the player y velocity
    asl ; shift left to get the negative sign into the carry
    bcs subtract_vel_y ; branch to subtraction if negative bit (carry) is set
        ; else add y velocity
        lda player_vel_y
        and #%01111111 ; get the y velocity without the negative sign
        sta temp_zp_byte0 ; store in temp address to later add it
        lda player_y
        adc temp_zp_byte0 ; add y velocity that was stored earlier
        sta player_y
    jmp end
subtract_vel_y:
    clc ; clear carry, as it is definetely set by the negative sign
    lda player_vel_y
    and #%01111111 ; get the y velocity without the negative sign
    sta temp_zp_byte0 ; store in temp address to later add it
    lda player_y
    sbc temp_zp_byte0 ; subtract y velocity that was stored earlier
    sta player_y

end:
    rts
.endproc

.proc update_player_sprite
    clc ; clear carry to not mess up calculations

    ; top left of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #0
 	sta oam + (0 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #0
 	sta oam + (0 * 4) + 3

    ; top right of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #0
 	sta oam + (1 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #8
 	sta oam + (1 * 4) + 3

    ; bottom left of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #8
 	sta oam + (2 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #0
 	sta oam + (2 * 4) + 3

    ; bottom right of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #8
 	sta oam + (3 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #8
 	sta oam + (3 * 4) + 3

    rts
.endproc