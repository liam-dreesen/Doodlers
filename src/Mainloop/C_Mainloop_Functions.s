;*****************************************************************
; Functions
;*****************************************************************

.proc start_gameplay_loop
	jsr play_music
	;Function is called when starting the gameplay loop

   lda #%00000001 ; S, s, E, e and P are 0, and B is 1
	sta game_info ; store changes into game_info

	;Tells the game to draw all the platforms
	lda #2
	sta nmi_ready

	;CODE THAT NEEDS TO HAPPEN EVERY TIME THE GAME STARTS HERE!!!!!!!!
   jsr intialize_specific_RAM_start_values
	jsr intialize_random_number
	jsr reset_enemies

	ldy #0 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
	jsr randomize_platform_arrays

	ldy #1 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
	jsr randomize_platform_arrays

	;; player setup
	; set player's start position
	lda #120
	sta player_x
	lda #200 ; DON'T PUT TO 0 TO AVOID PHYSICS GLITCHES!
	sta player_y
   lda #0 ; puts the decimal point to 0 aswell
   sta player_y_decimal

   ;set players start velocity 
   lda #3
   sta player_velocity
   lda #0
   sta player_velocity_decimal

	; set player movement info
	lda #%00000001 ; R = 1 (player will move relative to the screen), U = 1 (player will move up)
	sta player_movement
	; load the player's sprite to OAM
	jsr load_player_sprite

	; reset score
	lda #0
	sta score
	sta score + 1

   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform
   jsr activate_next_moving_platform

	rts
.endproc

.proc update_player
   jsr update_player_jump ; call function for player jumping

   jsr velocity_handling ; jumps to all the logic of velocity and player y movement
   jsr update_player_horizontal_movement ; calls funtion for horizontal movement
    
   ; update the player sprite after all calculations are done
   jsr update_player_sprite

   rts ; returns
.endproc

.proc velocity_handling

   GRAVITY = 15 ; this is on the decimal so the fastest you can accelatate down is 256 aka 1 pixel a frame
   START_SCROLL_ON_Y = 120 ; the y position at which player stops relative movement and starts dragging the screen
   
   lda player_movement ; loads player_movement in A
   lsr ; shifts twice to get N into carry
   lsr ; ^
   bcc :+ ; branches if we are going up aka N is 0, to do right velocity change
      clc ; clears carry for addition
      lda player_velocity_decimal ; loads player velocity decimal point into A 
      adc #GRAVITY ; adds the gravity from set player velocity decimal, going down more
      sta player_velocity_decimal ; stores the decimal point again
      bcc skip_acceleration ; check if an underflow happened, overflow in reverse, which sets the carry flag after adc
         inc player_velocity ; makes player_velocity bigger into the negative (aka smaller technically)
      jmp skip_acceleration ; jumps to end of acceleration logic
: ; here if still going up
   sec ; set carry for substraction
   lda player_velocity_decimal ; loads velocity decimal
   sbc #GRAVITY ; substracts the gravity from it 
   bcs :++ ; branches or skips over if no underflow happened
      ldx player_velocity  ;load palyer_velocity in X
      cpx #0 ; compare it to 0, to check if we need to flip the direction we are going (negative velocity)
      bne :+ ; skip if not the case
         eor #$FF ; xor all bits to inverse the velocity decimal, so instead of getting -0.99 for example you get -0.01 (how substraction works)
         clc ; clear carry for adding 1
         adc #1 ; add 1 to A to get the correct inversion
         sta player_velocity_decimal ; stores correct decimal
         lda player_movement ; loads player_movement
         ora #%00000010 ; flips the N bit bc now we are going negative 
         sta player_movement ; restores it
         jmp skip_acceleration ; skip to end of acceleration
   : ; here if not 0 yet
      dec player_velocity ; deceases player_velocity (going slower)
: ; here always accept when player_velocity was 0 (read above)
   sta player_velocity_decimal ; stores correct velocity decimal

skip_acceleration:

   lda player_movement ; loads player_movement to check if we are going down or up
   lsr ; twice to get N int o carry 
   lsr ; ^
   bcc :+ ; branches if its not negative aka going up (N = 0)
      
      ; GOING DOWN

      lda player_y_decimal ; loads player_y_decimal into A
      clc ; clears carry for addition
      adc player_velocity_decimal ; adds the velocity decimal to the players decimal
      sta player_y_decimal ; stores the updated player decimal

      lda player_y ; loads player_y into A
      adc player_velocity ; adds the player veocity to the players y keeping in mind the carry of decimal overflow (down down)
      sta player_y ; actually storing the updated player_y

      lda player_movement ; loads player_movement into A
      ora #%00000001 ; sets the R bit on 1 bc we are moving relative to the screen
      sta player_movement ; stores the updated player_movement

      lda player_y ; load player_y into A
      cmp #240 ; compare player_y to 240
      bmi skip_velocity ; if player_y is less than 240, branch to end
         jsr end_game ; if player_y is more than 240, call end_game, meaing you died

      jmp skip_velocity ; skips to the end of velocity

: ; here if going up
   lda player_y ; load player y into A
   cmp #START_SCROLL_ON_Y ; compares it to the start scrolling value
   bmi :+ ; branches if not moving relative to screen anymore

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
      
      bcs :+ ; branches if carry is still set meaning a underflow didn't happen
         ; scroll_y goes under 0 so need to reset to 239 instead of of 255
         
         sec ; set carry for sbc
         sbc #16 ; substracts 16 to get to 239, this keeps in mind if the value was 254, the new value willa also be 238
         tax ; stores the updated scroll_y into X for safe keeping, we need A for other stuff rq
         lda player_movement ; loads player_movement into A
         ora #%00001000 ; turn A bit on, telling the function scroll_behaviour in vblank to switch from what nametable thescroll_y is added from
         sta player_movement ; stores updated player_movement
         lda #1 ; load 1 into A
		   sta enemies_did_nametable_change ;this is needed because i need to also subtract some movement from them enemies
         txa ; retrieves the scroll_y from X back into A
:
      ldx scroll_y ; loads old scroll_y into X for later compare 

      sta scroll_y ; stores the updated scroll_y

      cpx scroll_y ; compares the old scroll_y with the new one to see if we scrolled one up
      beq :+ ; branches if we did not scroll up
         ;; check that scroll_y is a legal value
         lda scroll_y
         sec
         sbc #239
         bcc :+
            ; if no overflow 0 -> 255 occurred -> scroll_y > 239
            brk ; scroll_y cannot be bigger then 239
            rts
         :
         ;; end check

         ;; setting the distance scrolled since last frame into the parameter to be passed: temp_zp_byte1
         ; remember scrolling bottom to top means decrementing from scroll (so last_value - current_value to get distance between, cuz last_value>current_value)
         tax ; setting last scroll value to A 
         sec ; setting carry before subtraction
         sbc scroll_y ; getting distance between: old - current
         bcs :+ ; if not going from 0 -> 255 (so no negative overflow)
            ;; in case of overflow (now negative number), add 240 to it 240 = height in pixels (0-239) ; e.g.: 1-239 + 240 = 2 (correct distance between)
            clc ; clear carry before addition
            adc #240 ; now we have correct distance between ; yes 240 and not 239
         :
         sta temp_zp_byte1 ; storing as parameter for functions underneath
         ;; end setup param temp_zp_byte_1

         ;; function calls that need to happen when scrolling occured:
         jsr update_new_platform_runtime ; update new platform in nametable per 8 pixels scrolled
         ;jsr scroll_moving_platforms ; scroll all platforms down by a pixel ; USES PARAM temp_zp_byte1 ; DO NOT REMOVE THE CODE ABOVE THAT SETS THIS PARAMETER
         jsr add_score ; calls function to add the score according to the scroll_y increasing
         ;; end function calls when scrolled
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
   bne check_right_movement ; jumps to next : if not pressed
      lda player_movement ;Load the player movement
      and #%00000100 ;Check if the player was already going left
      cmp #%00000100
      beq move_player_left ;If it was already going left, dont change the flip
         lda #<(oam + (0 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress ;Store
         lda #>(oam + (0 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress + 1 ;Store
         jsr horizontal_flip_4_sprite ;Flip sprite

      move_player_left:
      dec player_x ; decreases the x position if pressed
      dec player_x ; decreases the x position if pressed
      lda player_movement ; load player_movement into A
      ora #%00000100 ; set L to 1 (player is moving left)
      sta player_movement ; store new player_movement

check_right_movement:
   lda input_buffer ; loads input_buffer into A
   and #PAD_RIGHT ; does an and to get only the value if PAD_RIGHT
   cmp #PAD_RIGHT ; checks if PAD_RIGHT bit was actually pressed
   bne end ; jumps to next : if not pressed
      lda player_movement 
      and #%00000100 ;Check if the player was already going right
      cmp #%00000100 ;Load the player movement
      bne move_player_right ;If it was already going right, dont change the flip
         lda #<(oam + (0 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress ;Store
         lda #>(oam + (0 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress + 1 ;Store
         jsr horizontal_flip_4_sprite ;Flip sprite

      move_player_right:
      inc player_x ; increases the x position if pressed
      inc player_x ; increases the x position if pressed
      lda player_movement ; load player_movement into A
      and #%11111011 ; set L to 0 (player is moving right)
      sta player_movement ; store new player_movement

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
      jsr player_jump

end:
   rts
.endproc
.proc player_jump
	lda #3
	sta player_velocity
	lda #0
	sta player_velocity_decimal
	lda player_movement
	and #%11111101
	sta player_movement

play_jump_sound:
   lda #PLAYER_JUMP_SOUND_INDEX
   ldx #CHANNEL_PULSE1
   jsr play_sfx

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
         sec ; set carry for subtraction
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
   ;cmp #0 ; compare nametable y to 0 ; this is a wasted instruction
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

   ;; new code for transparent and cloud platforms
   asl ; get first T into the carry (ATTXXXXX)
   bcc no_collision ; if carry is clear (T is 0), the platform is not collideable, so branch to no collision
   ;following in case not transparent platform
   and #%10000000 ; get only the second T in A
   pha ; push second T to stack, will need it later
   ;; end new code for transparent and cloud platforms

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
      pla ; get rid of stack entry keeping track of type platform
      jmp no_collision ; otherwise jump to no collision
   :
      ; platform is right to the player
      clc ; clear carry
      lda temp_zp_byte0 ; load platform x that is stored in temp_zp_byte0 into A
      sbc player_x ; subtract player_x to get absolute x difference
      cmp #PLAYER_WIDTH ; compare to player width when the platform is to the right
      bmi collision ; branch to collision if x difference is less than the player's width
      pla ; get rid of stack entry keeping track of type platform
      jmp no_collision ; otherwise jump to no collision

collision:
   sec ; set carry (carry = 1 means there is collision)
   pla ; get Type collideable platform back
   beq :+
      ;; in case platform is of type cloud (T2 == 1)
      ; KEEP IN MIND: has arguments X = row, temp_zp_byte2 = nametable (like they were set up for the previous part of this collision function)
      jsr collide_with_cloud_platform
   :
   ;jmp end ; jump to end
   rts ; rts will save an instruction instead of jumping to end
no_collision:
   clc ; clear carry (carry = 0 means there is no collision)

;end:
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
