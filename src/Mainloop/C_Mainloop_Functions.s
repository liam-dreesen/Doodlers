;*****************************************************************
; Functions
;*****************************************************************

.proc update_player
   jsr update_player_jump ; call function for player jumping

   jsr velocity_handling
   ; jsr update_player_vertical_movement ; calls function for vertical movement
   jsr update_player_horizontal_movement ; calls funtion for horizontal movement
    
   ; update the player sprite after all calculations are done
   jsr update_player_sprite

   rts ; returns
.endproc


.proc update_player_vertical_movement
   ;; constants
   START_SCROLL_ON_Y = 120 ; the y position at which player stops relative movement and starts dragging the screen
   JUMP_TIME = 60 ; the frames (or time) the player moves upwards

   lda player_movement
   lsr ; shift right once to get R into the carry
   lsr ; shift right second time to get U into the carry
   bcs going_up_logic ; checks if U is 1 (meaning going up) jumps to going_up_logic, otherwise goes down and jmp to end
      inc player_y ; so player goes down
      jmp skip_to_end ; jumps to end

going_up_logic:
   inc player_jump_timer ; increases the jump timer
   lda player_jump_timer ; loads it in A
   cmp #JUMP_TIME ; checks if the player_timer has reached the end
   bne :+ ; branch to the next : if not yet does, otherwise resets the whole timer and makes the player go down
      lda #0 ; sets A to 0
      sta player_jump_timer ; resets the timer to 0
      lda player_movement ; loads player_movement into A
      and #%11111101 ; sets U to 0 so it goes down
      sta player_movement ; stores updated player_movement back
      lda player_movement ; loads player_movement into A
      ora #%00000001 ; sets R to 1 for movement to be relative to the screen
      sta player_movement ; stores updated player_movement back
      jmp skip_to_end ; skip rest of logic
:

   lda player_movement
   lsr ; get R into the carry by shifting right
      bcc skip_to_end ; branch to move relative to screen aka if R is 1
      ; move_relative_to_screen:
      dec player_y ; moves the player up
      lda player_y ; loads player_y into A
      cmp #START_SCROLL_ON_Y ; checks if it has passed the strart_scrolling value
      bpl skip_to_end ; jumps to toggle_relative if it has passed
         ; toggle_relative:
         lda player_movement ; loads player_movement into  to toggle R
         and #%11111110 ; setting R to 0 aka start moving screen instead of player
         sta player_movement ; stores the updated player_movement


skip_to_end:

   rts

.endproc

.proc velocity_handling

   GRAVITY = 10 ; this is on the decimal so the fastest you can accelatate down is 256 aka 1 pixel a frame
   START_SCROLL_ON_Y = 120 ; the y position at which player stops relative movement and starts dragging the screen
   
   lda player_movement
   lsr 
   lsr 
   bcc :+
      clc ; sets carry for subtract
      lda player_velocity_decimal ; loads player velocity decimal point into A 
      adc #GRAVITY ; substracts the gravity from set player velocity decimal
      sta player_velocity_decimal ; stores the decimal point again
      bcc skip_acceleration ; check if an underflow happened, overflow in reverse, which clears the carry flag after sbc
         dec player_velocity ; inc the player_velocity to make it more negative
      jmp skip_acceleration
:
   sec
   lda player_velocity_decimal
   sbc #GRAVITY
   bcs :++
      ldx player_velocity
      cpx #0
      bne :+
         eor #$FF
         clc
         adc #1
         sta player_velocity_decimal
         lda player_movement
         ora #%00000010
         sta player_movement
         jmp skip_acceleration
   :
      dec player_velocity
:
   sta player_velocity_decimal


skip_acceleration:

   lda player_movement
   lsr
   lsr 
   bcc :+ ; branches if its not negative aka going up
      
      ; GOING DOWN

      lda player_velocity ; this is all to flip the value from negative to positive
      eor #$FF ; xor the whole byte to all bits are flipped
      clc ; clear carry for adding
      adc #1 ; add one so its now sign flip
      sta temp_zp_byte0 ; stores flipped sign into a temp storage to use later

      lda player_y_decimal ; loads player_y_decimal into A
      clc ; clears carry for addition
      adc player_velocity_decimal ; adds the velocity decimal to the players decimal
      sta player_y_decimal ; stores the updated player decimal

      lda player_y ; loads player_y into A
      adc temp_zp_byte0 ; use the flipped sign number so its going the right way
      sta player_y

      lda player_movement ; loads player_movement into A
      ora #%00000001 ; sets the R bit on 1 bc we are moving relative to the screen
      sta player_movement ; stores the updated player_movement

      jmp skip_velocity ; skips to the end of velocity
: ; here if going up
   lda player_y 
   cmp #START_SCROLL_ON_Y
   bmi :+ ; branches if not moving relative to screen

      ; GOING UP RELATIVE

      lda player_y_decimal ; load players decimal into A
      sec ; sec carry for substraction
      sbc player_velocity_decimal ; substract the velocity decimal
      sta player_y_decimal ; stores the updated player decimal

      lda player_y ; loads the players y pos
      sbc player_velocity ; substracts the velocity from the player to go UP
      sta player_y ; stores the updated y pos

      lda player_movement ; loads player_movement into A 
      ora #%00000001 ; sets R to 1 bc we are going up relative
      sta player_movement ; stores the updated player_movement

      jmp skip_velocity ; skips to the end of velocity
: ; here if not moving relative aka the screen is scrolling

      ; GOING UP WITH SCROLLING

      lda player_y_decimal ; load players decimal into A
      sec ; sec carry for substraction
      sbc player_velocity_decimal ; substract the velocity decimal
      sta player_y_decimal ; stores the updated player decimal

      lda scroll_y ; loads scroll_y
      sbc player_velocity ; substracts the velocity from the scroll, meaning going up
      bcs :+
      sec
      sbc #16
      sta scroll_y ; stores the updated scroll_y
      lda player_movement
      ora #%00001000
      sta player_movement
      sec
      bcs :++
:
      sta scroll_y ; stores the updated scroll_y
:
      lda player_movement ; loads player_movement into A
      and #%11111110 ; sets R to 0 bc we are NOT moving relative to the screen
      sta player_movement ; stores the updated player_movement

      jmp skip_velocity ; skips to the end of velocity


skip_velocity: 

   rts

.endproc

.proc update_player_horizontal_movement

   lda input_buffer ; loads input_buffer into A
   and #PAD_LEFT ; does an and to get only the value if PAD_LEFT
   cmp #PAD_LEFT ; checks if PAD_LEFT bit was actually pressed
   bne :+ ; jumps to next : if not pressed
   
   dec player_x ; decreases the x position if pressed
   dec player_x
   lda player_movement ; load player_movement into A
   ora #%00000100 ; set L to 1 (player is moving left)
   sta player_movement ; store new player_movement
:
   lda input_buffer ; loads input_buffer into A
   and #PAD_RIGHT ; does an and to get only the value if PAD_RIGHT
   cmp #PAD_RIGHT ; checks if PAD_RIGHT bit was actually pressed
   bne :+ ; jumps to next : if not pressed

   inc player_x ; increases the x position if pressed
   inc player_x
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

   lda player_movement
   lsr
   lsr
   bcc end

   jsr get_player_collision ; call this function to store if there is collision in the carry
   bcc end ; if carry is not set, there was no collision, so skip jumping
jump:
   lda #2
	sta player_velocity
   lda #128
   sta player_velocity_decimal
   lda player_movement
   and #%11111101
   sta player_movement

end:
   rts
.endproc

;; Stores if player has collided with a platform in the CARRY!
.proc get_player_collision
   ;; constants
   PLAYER_WIDTH = 12 ; player width in pixels (not 16, because player sprite's body is only 12 pixels, other 4 are for the mouth)
   PLATFORM_WIDTH = 24 ; platform width in pixels (3 tiles, so 8 * 3 = 24)

   lda player_movement ; load player_movement into A
   and #%01111111 ; reset S to 0
   sta player_movement ; store changed player_movement

   clc ; clear carry
   lda player_y ; load player_y into A
   adc #16 ; add 16 to player_y to get player's bottom position
   clc ; clear carry
   adc scroll_y ; add the scroll_y to player_y to get the player's world position
   sta temp_zp_byte0 ; store player world y position into temp_zp_byte0
   bcc :+ ; if carry is clear, branch to next :
      clc ; clear carry
      adc #16 ; add 16 if overflown (256 - 240 = 16 <- these are the lost pixels, when overflowing)
      sta temp_zp_byte0 ; store player world y position into temp_zp_byte0

      lda player_movement ; load player_movement into A
      ora #%10000000 ; set S to 1
      sta player_movement ; store changed player_movement

      jmp :++
   :
      cmp #240 ; compare player world y to 240
      bmi :+ ; if player world y is less than 240 branch to next :
         ; otherwise player world y is more than 240
         clc ; clear carry
         sbc #240 ; subtract 240
         sta temp_zp_byte0 ; store player world y position into temp_zp_byte0
         
         lda player_movement ; load player_movement into A
         ora #%10000000 ; set S to 1
         sta player_movement ; store changed player_movement
   :

   jsr get_platform_index_at_y ; call this function to get the platform index at the player's position!
   lda temp_zp_byte0 ; load the platform index from temp_zp_byte0
   tax ; and put it into the X register

   jsr get_player_nametable_y ; call this function to get the player's nametable
   lda temp_zp_byte2 ; load the nametable y from temp_zp_byte2
   cmp #0 ; compare nametable y to 0
   bne :+ ; if nametable y is not 0, branch to next : to load from 2nd nametable
      ; otherwise nametable y is 0, so load from 1st nametable
      lda platform_array_nametable_1, X ; load the platform of index stored in X from nametable 1
      jmp :++ ; jump to 2nd next :
   :
      ; nametable y is 1, so load from 2nd nametable
      lda platform_array_nametable_2, X ; load the platform of index stored in X from nametable 2
   :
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

; Stores y of the nametable that the player is on into temp_zp_byte2
.proc get_player_nametable_y
   lda player_movement ; load player_movement into A
   asl ; arithmetic bit shift left to get S into the carry
   bcs switch_nametable ; branch to switch_nametable if carry is set (S = 1)

   ; otherwise store the scroll's nametable y position
   lda ppu_control_copy ; load ppu_control_copy
   lsr ; shift right to get current nametable x into carry
   lsr ; shift right again to get current nametable y into carry
   bcs :+ ; branch to next : if carry is set
      lda #0 ; 0 if carry is clear
      sta temp_zp_byte2 ; store result into temp_zp_byte2
      jmp :++
   :
      lda #1 ; 1 if carry is set
      sta temp_zp_byte2  ; store result into temp_zp_byte2
   :
   jmp end
switch_nametable:
   lda ppu_control_copy ; load ppu_control_copy
   lsr ; shift right to get current nametable x into carry
   lsr ; shift right again to get current nametable y into carry
   bcs :+ ; branch to next : if carry is set
      lda #1 ; 1 if carry is clear (!0 = 1)
      sta temp_zp_byte2 ; store result into temp_zp_byte2
      jmp :++
   :
      lda #0 ; 0 if carry is clear (!1 = 0)
      sta temp_zp_byte2 ; store result into temp_zp_byte2
   :
end:
   rts
.endproc
