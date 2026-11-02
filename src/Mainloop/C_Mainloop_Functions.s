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
   JUMP_SPEED = 1 ; the speed with which player moves during the jump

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
   ; lda player_y ; load player_y into
   ; clc ; clear carry
   ; sbc #JUMP_SPEED ; subtract JUMP_SPEED from A
   ; sta player_y ; store new player_y from A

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
   ;; constants
   BOTTOM_Y = 224 ; 240 (screen y size) - 16 (full sprite size) = 224


   ; lda player_y ; loads the value of player_y into A
   ; cmp #BOTTOM_Y ; checks if player_y value is bigger than or bellow the BOTTOM_Y
   ; bpl jump ; jumps if player_y is bigger than BOTTOM_Y
   
   jsr get_player_collision ; call this function to store if there is collision in the carry
   bcs jump ; if carry is set, there was collision, so branch to jump
      jmp end ; otherwise end the update
jump:
   lda player_movement ; loads player_movement into A
   ora #%00000010 ; set U to 1 so the player goes up, meaning player jumps
   sta player_movement ; stores updates player_movement back
end:
   rts
.endproc

;; stores if player has collided with a platform in the CARRY!!
.proc get_player_collision
   PLAYER_WIDTH = 16 ; player width in pixels
   PLATFORM_WIDTH = 24 ; platform width in pixels

   clc ; clear carry
   lda player_y ; load player_y into A
   adc scroll_y ; add the scroll_y to player_y to get the player's world position
   ; pha ; push player world y to the stack
   jsr get_platform_index_at_y ; call this function to get the platform index at the player's position!

   ; pla ; pull the platform's index from the stack
   tax ; and put it into the X register

   lda platform_array_nametable_1, X ; load the platform of index X

   asl ; get A into the carry
   bcc no_collision ; if A is 0, the platform is not active, so branch to no collision

   and #%00011111 ; get the x position of the platform
   sta temp_zp_byte0 ; store it in temp_zp_byte0 to reuse later

   lda temp_zp_byte0 ; load platform x from temp_zp_byte0 into A
   cmp player_y
   bmi :+ ; branch to next : if platform x is bigger than player x (platform is to the right)
      ; else the platform is to the left of the player
      clc ; clear carry
      lda player_y ; load player_y into A
      sbc temp_zp_byte0 ; subtract platform x stored in temp_zp_byte0 to get absolute x difference
      cmp #PLATFORM_WIDTH ; compare to platform width when the platform is to the left
      bmi collision ; branch to collision if x difference is less than the platform's width
      jmp no_collision ; otherwise jump to no collision
   :
      ; platform is right to the player
      clc ; clear carry
      lda temp_zp_byte0 ; load platform x that is stored in temp_zp_byte0 into A
      sbc player_y ; subtract player_y to get absolute x difference
      cmp #PLAYER_WIDTH ; compare to player width when the platform is to the right
      bmi collision ; branch to collision if x difference is less than the player's width
      jmp no_collision ; otherwise jump to no collision

collision:
   sec ; set carry (carry = 1 means there is collision)
   jmp end
no_collision:
   clc ; clear carry (carry = 0 means there is no collision)

end:
   rts
.endproc

;; !!! HOW TO USE !!!
;; Push the world y position onto the stack before calling this function!!!
;; Put the world y position into A before calling this function!!!
;; Index of the platform on this world y position will be pushed to stack and can be pulled after this function was called
.proc get_platform_index_at_y
   ; pla ; pulls the return address from the stack
   ; sta temp_zp_byte0 ; store the return address into temp_zp_byte0 to later push it back

   ; pla ; pull the platform index from the stack

   ; bit shift right 3 times to divide by 8 (2 ^ 3 = 8)
   lsr ; bit shift right to divide by 2 (total division = 2)
   lsr ; bit shift right to divide by 2 again (total division = 4)
   lsr ; bit shift right to divide by 2 again (total division = 8)

   ; pha ; push platform index to the stack

   ; lda temp_zp_byte0 ; load return address from temp_zp_byte0 into A
   ; pha ; push return address back to the stack
   rts ; return from this subroutine
.endproc