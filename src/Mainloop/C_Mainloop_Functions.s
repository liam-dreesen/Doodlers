;*****************************************************************
; Functions
;*****************************************************************

.proc update_player
    ;; constants
    BOTTOM_Y = 224 ; 240 (screen y size) - 16 (full sprite size) = 224

    lda player_y ; loads the value of player_y into A
    cmp #BOTTOM_Y ; checks if player_y value is bigger then or below the BOTTOM_Y
    bpl jump ; jumps to jump of so 
        jmp continue ; otherwise continue
jump:
    lda player_movement ; loads player_movement into A
    eor #%00000010 ; toggle U to jump, so it goes up
    sta player_movement ; stores updates player_movement back

continue:
    jsr update_player_vertical_movement ; calls function for vertical movement
    jsr update_player_horizontal_movement ; calls funtion for horizontal movement
    ; update the player sprite after all calculations are done
    jsr update_player_sprite

    rts ; returns
.endproc


.proc update_player_vertical_movement
    ;; constants
    STOP_Y = 120 ; the y position at which player stops relative movement and starts dragging the screen
    TIMER_STOP = 80 ; max frames for the timer; this determines for how long will the player be dragging the screen

    lda player_movement
    lsr ; get R into the carry by shifting right
    bcc move_along_screen ; branch to moving along if R is 0
        jmp move_relative_to_screen

move_along_screen:
    inc player_timer ; increment the timer
    lda player_timer
    cmp #TIMER_STOP ; check if timer has reached the max count
    beq toggle_relative ; start moving relatively if timer ended
        jmp end ; else jump to the end of the subroutine
toggle_relative:
    lda #0
    sta player_timer
    lda player_movement
    eor #%00000001 ; toggle R bit
    sta player_movement
    
    jmp end

move_relative_to_screen:
    lda player_movement
    lsr ; shift right once to get R into the carry
    lsr ; shift right second time to get U into the carry
    bcs move_up ; if U is 1, branch to move up
        ; else move down
        inc player_y
        jmp end
move_up:
    dec player_y
    
    lda player_y
    cmp #STOP_Y
    bmi start_moving_along
        jmp end
start_moving_along:
    lda player_movement
    and #%11111100 ; setting R and U to 0
    sta player_movement

end:
    rts
.endproc

.proc update_player_horizontal_movement

   lda input_buffer ; loads input_buffer into A
   and #PAD_LEFT ; does an and to get only the value if PAD_LEFT
   cmp #PAD_LEFT ; checks if PAD_LEFT bit was actually pressed
   bne :+ ; jumps to next : if not pressed
   dec player_x ; decreases the x position if pressed
:
   lda input_buffer ; loads input_buffer into A
   and #PAD_RIGHT ; does an and to get only the value if PAD_RIGHT
   cmp #PAD_RIGHT ; checks if PAD_RIGHT bit was actually pressed
   bne :+ ; jumps to next : if not pressed
   inc player_x ; increases the x position if pressed
:

   rts

.endproc

; .proc update_player_vel_y
;     lda player_vel_y ; load the player y velocity
;     asl ; shift left to get the negative sign into the carry
;     bcs subtract_vel_y ; branch to subtraction if negative bit (carry) is set
;         ; else add y velocity
;         lda player_vel_y
;         and #%01111111 ; get the y velocity without the negative sign
;         sta temp_zp_byte0 ; store in temp address to later add it
;         lda player_y
;         clc ; clear carry
;         adc temp_zp_byte0 ; add y velocity that was stored earlier
;         sta player_y
;     jmp end
; subtract_vel_y:
;     lda player_vel_y
;     and #%01111111 ; get the y velocity without the negative sign
;     sta temp_zp_byte0 ; store in temp address to later add it
;     lda player_y
;     clc ; clear carry
;     sbc temp_zp_byte0 ; subtract y velocity that was stored earlier
;     sta player_y

; end:
;     rts
; .endproc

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