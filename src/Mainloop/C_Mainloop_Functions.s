;*****************************************************************
; Functions
;*****************************************************************

.proc update_player
   jsr update_player_jump ; call function for player jumping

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
   cmp #JUMP_LENGTH ; checks if the player_timer has reached the end
   bne :+ ; branch to the next : if not yet does, otherwise resets the whole timer and makes the player go down
      lda #0 ; sets A to 0
      sta player_jump_timer ; resets the timer to 0
      lda player_movement ; loads player_movement into A
      and #%11111101 ; sets U to 0 so it goes down
      sta player_movement ; stores updated player_movement back
      lda player_movement ; loads player_movement into A
      ora #%00000001 ; sets R to 1 for movement to be relative to the screen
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
   lda player_movement ; load player_movement into A
   ora #%00000100 ; set L to 1 (player is moving left)
   sta player_movement ; store new player_movement
:
   lda input_buffer ; loads input_buffer into A
   and #PAD_RIGHT ; does an and to get only the value if PAD_RIGHT
   cmp #PAD_RIGHT ; checks if PAD_RIGHT bit was actually pressed
   bne :+ ; jumps to next : if not pressed

   inc player_x ; increases the x position if pressed
   lda player_movement ; load player_movement into A
   and #%11111011 ; set L to 0 (player is moving right)
   sta player_movement ; store new player_movement
:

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

   clc ; clear carry to not mess up calculations
   ; top right of the player's sprite
   ; set sprite Y
 	lda player_y
    adc #0
 	sta oam + (1 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #8
 	sta oam + (1 * 4) + 3

   clc ; clear carry to not mess up calculations
   ; bottom left of the player's sprite
   ; set sprite Y
 	lda player_y
    adc #8
 	sta oam + (2 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #0
 	sta oam + (2 * 4) + 3

   clc ; clear carry to not mess up calculations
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

.proc update_player_jump
   jsr get_player_collision ; call this function to store if there is collision in the carry
   bcc end ; if carry is not set, there was no collision, so skip jumping
jump:
   lda player_movement ; loads player_movement into A
   ora #%00000010 ; set U to 1 so the player goes up, meaning player jumps
   sta player_movement ; stores updates player_movement back
end:
   rts
.endproc

;; Stores if player has collided with a platform in the CARRY!
.proc get_player_collision
   ;; constants
   PLAYER_WIDTH = 12 ; player width in pixels (not 16, because player sprite's body is only 12 pixels, other 4 are for the mouth)
   PLATFORM_WIDTH = 24 ; platform width in pixels (3 tiles, so 8 * 3 = 24)

   clc ; clear carry
   lda player_y ; load player_y into A
   adc #16 ; add 16 to player_y to get player's bottom position
   ;; TODO: collision with scrolling
   ; clc ; clear carry
   ; adc scroll_y ; add the scroll_y to player_y to get the player's world position
   sta temp_zp_byte0

   jsr get_platform_index_at_y ; call this function to get the platform index at the player's position!
   lda temp_zp_byte0 ; load the platform index from temp_zp_byte0
   tax ; and put it into the X register

   lda platform_array_nametable_1, X ; load the platform of index store in X
   sta temp_zp_byte0 ; store this platform into temp_zp_byte0 to reuse it later

   lda temp_zp_byte0 ; load platform stored in temp_zp_byte0
   asl ; get A into the carry
   bcc no_collision ; if carry is clear (A is 0), the platform is not active, so branch to no collision

   lda temp_zp_byte0 ; load platform stored in temp_zp_byte0
   and #%00011111 ; get the platform's tile x

   ; bit shift left 3 times to multiply by 8 (2 ^ 3 = 8), to get the platform's x position in pixels
   asl ; bit shift left to multiply by 2 (total multiplication = 2)
   asl ; bit shift left to multiply by 2 (total multiplication = 4)
   asl ; bit shift left to multiply by 2 (total multiplication = 8)
   sta temp_zp_byte0 ; store platform x position in temp_zp_byte0 to reuse later

   clc ; clear carry
   lda temp_zp_byte0 ; load platform x from temp_zp_byte0 into A
   cmp player_x ; compare to player_x
   bpl :+ ; branch to next : if platform x is bigger than player x (platform is to the right)
      ; else the platform is to the left of the player
      clc ; clear carry
      lda player_x ; load player_x into A
      sbc temp_zp_byte0 ; subtract platform x stored in temp_zp_byte0 to get absolute x difference
      cmp #PLATFORM_WIDTH ; compare to platform width when the platform is to the left
      bmi collision ; branch to collision if x difference is less than the platform's width
      jmp no_collision ; otherwise jump to no collision
   :
      ; platform is right to the player
      clc ; clear carry
      lda temp_zp_byte0 ; load platform x that is stored in temp_zp_byte0 into A
      sbc player_x ; subtract player_x to get absolute x difference
      cmp #PLAYER_WIDTH ; compare to player width when the platform is to the right
      bmi collision ; branch to collision if x difference is less than the player's width
      jmp no_collision ; otherwise jump to no collision

collision:
   sec ; set carry (carry = 1 means there is collision)
   jmp end ; jump to end
no_collision:
   clc ; clear carry (carry = 0 means there is no collision)

end:
   rts
.endproc

;; !!! HOW TO USE !!!
;; Put the world y position into temp_zp_byte0 before calling this function!!!
;; Index of the platform on this world y position will be pushed to stack and can be pulled after this function was called
.proc get_platform_index_at_y
   lda temp_zp_byte0 ; load platform's world y position from temp_zp_byte0

   ; bit shift right 3 times to divide by 8 (2 ^ 3 = 8)
   lsr ; bit shift right to divide by 2 (total division = 2)
   lsr ; bit shift right to divide by 2 again (total division = 4)
   lsr ; bit shift right to divide by 2 again (total division = 8)
   
   sta temp_zp_byte0 ; store platform's index in temp_zp_byte0

   rts ; return from this subroutine
.endproc