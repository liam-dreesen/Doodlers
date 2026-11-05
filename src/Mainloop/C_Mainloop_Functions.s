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
   START_SCROLL_ON_Y = 120 ; the y position at which player stops relative movement and starts dragging the screen
   JUMP_LENGTH = 255 ; max frames for the timer; this determines for how long will the player be dragging the screen

   lda player_movement
   lsr ; shift right once to get R into the carry
   lsr ; shift right second time to get U into the carry
   bcs going_up_logic ; checks if U is 1 (meaning going up) jumps to going_up_logic, otherwise goes down and jmp to end
      inc player_y ; so player goes down
      jmp end ; jumps to end

going_up_logic:
   inc player_jump_timer ; increases the jump timer
   lda player_jump_timer ; loads it in A
   cmp #JUMP_LENGTH ; checks of the player_timer has reached the end
   bne :+ ; branch to the next : if not yet does, otherwise resets the whole timer and makes the player go down
      lda #0 ; sets a to 0
      sta player_jump_timer ; resets the timer to 0
      lda player_movement ; loads player_movement into A
      and #%11111101 ; sets U to 0 so it goes down
      sta player_movement ; stores updated player_movement back
      lda player_movement ; loads player_movement into A
      ora #%00000001 ; sets the R to be relative to screen
      sta player_movement ; stores updated player_movement back
      jmp end ; skip rest of logic
:

   lda player_movement
   lsr ; get R into the carry by shifting right
   bcs move_relative_to_screen ; branch to move relative to screen aka if R is 1
      jmp end

move_relative_to_screen: ; redundent label but clearer
   dec player_y ; moves the player up
   lda player_y ; loads player_y into A
   cmp #START_SCROLL_ON_Y ; checks if it has passed the strart_scrolling value
   bmi toggle_relative ; jumps to toggle_relative if it has passed
      jmp end ; jumps to end if not

toggle_relative: ; also a redundent label but a bit clearer
   lda player_movement ; loads player_movement into  to toggle R
   and #%11111110 ; setting R to 0 aka start moving screen instead of player
   sta player_movement ; stores the updated player_movement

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




