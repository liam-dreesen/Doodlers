; this function updates both players and uses basically every function is this folder
.proc update_players

   ldx #0 ; current player logic
   stx current_player_logic ; "  "
loop:

   jsr update_player_jump ; call function for player jumping
   jsr update_player_vertical_movement ; jumps to all the logic of velocity and player y movement
   jsr update_player_horizontal_movement ; calls funtion for horizontal movement
    
   ; update the player sprite after all calculations are done
   jsr update_player_sprite

   jsr update_animation

   lda game_info ; loads game_info
   and #%00000100 ; masks the T bit (two player)
   cmp #%00000100
   bne :+; branches if equal to 0 meaning its single player
      inc current_player_logic ; increases the current player logic
      ldx current_player_logic ; stores it again
      cpx #2 ; compares it to the amount of players there are (1 if single player, 2 if duo player)
      bne loop ; loops back if there is still a player to be loaded
         ldx #0                   ; resets the current player logic back to 0
         stx current_player_logic ; "  "
:

   rts ; returns

.endproc

.proc update_animation

   ldx current_player_logic ; loads the current palyer logic into X

   lda players_movement, X ; loads palyers movement to get the J bit
   and #%00010000 ; "  "
   beq end ; branches to the end of J bit is 0

   lda players_jump_animation_timer, X ; compares the players animation timer to 0, should only be true once, the first frame J is 1
   cmp #0 ; "  "
   bne :+ ; branches if not the case
      lda #JUMP_ANIMATION_TIME ; sets the timer to the correct count down number
      sta players_jump_animation_timer, X ; "  "
   :
   
   lda players_jump_animation_timer, X ; gonna check if we are in the last frame that J should be on
   cmp #1 ; last frame being 1
   bne end_reload_animation ; branches to just dec timer if not yet at 1

   ; here if last frame
   cpx #0 ; compares X with 0 to see if we are player 1 or player 2
   bne player2 ; branches to player2
      lda players_movement ; loads the first player movement
      and #%00000100 ; masks the L but to see if going left or right, important to load/change the correct sprites
      bne :+ ; branches if not looking Left
         ldy #((10 * 4) + 1) ; load into Y the correct number to get the bottom left of player 1
         lda #2 ; loads sprite 2 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((11 * 4) + 1) ; load into Y the correct number to get the bottom right of player 1
         lda #3 ; loads sprite 3 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
         jmp :++ ; skips over right looking logic
      :
         ; slightly different bc player is looking to other side
         ldy #((10 * 4) + 1) ; load into Y the correct number to get the bottom left of player 1
         lda #3 ; loads sprite 3 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((11 * 4) + 1) ; load into Y the correct number to get the bottom right of player 1
         lda #2 ; loads sprite 2 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
      :
      jmp end_sprite_change ; skips over player 2 logic
   player2:
      lda players_movement + 1; loads the first player movement
      and #%00000100 ; masks the L but to see if going left or right, important to load/change the correct sprites
      bne :+ ; branches if not looking Left
         ldy #((14 * 4) + 1) ; load into Y the correct number to get the bottom left of player 2
         lda #2 ; loads sprite 2 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((15 * 4) + 1) ; load into Y the correct number to get the bottom right of player 2
         lda #3 ; loads sprite 3 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
         jmp :++ ; skips over right looking logic
      :
         ; slightly different bc player is looking to other side
         ldy #((14 * 4) + 1) ; load into Y the correct number to get the bottom left of player 2
         lda #3 ; loads sprite 3 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((15 * 4) + 1) ; load into Y the correct number to get the bottom right of player 2
         lda #2 ; loads sprite 2 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
      :
   end_sprite_change: ; this code is gonna set the J bit to 0

      lda players_movement, X ; loads correct player movement
      and #%11101111 ; sets J to 0
      sta players_movement, X ; stores updated 

   end_reload_animation: ; this code checks player timer, if not on 0 yet gonna dec the timer by 1

   lda players_jump_animation_timer, X ; loads correct player timer
   cmp #0 ; checks if 0
   beq :+ ; branches if so
      dec players_jump_animation_timer, X ; otherwise sub timer by 1
   :

   end:

   rts

.endproc

.proc update_player_vertical_movement

   ldy current_player_logic
   
   lda players_movement, Y ; loads player_movement in A
   lsr ; shifts twice to get N into carry
   lsr ; ^
   bcc :+ ; branches if we are going up aka N is 0, to do right velocity change
      clc ; clears carry for addition
      lda players_velocity_decimal, Y ; loads player velocity decimal point into A 
      adc #GRAVITY ; adds the gravity from set player velocity decimal, going down more
      sta players_velocity_decimal, Y ; stores the decimal point again
      bcc skip_acceleration ; check if an underflow happened, overflow in reverse, which sets the carry flag after adc
         tya
         tax
         inc players_velocity, X ; makes player_velocity bigger into the negative (aka smaller technically)
      jmp skip_acceleration ; jumps to end of acceleration logic
: ; here if still going up
   sec ; set carry for substraction
   lda players_velocity_decimal, Y ; loads velocity decimal
   sbc #GRAVITY ; substracts the gravity from it 
   bcs :++ ; branches or skips over if no underflow happened
      ldx players_velocity, Y  ;load palyer_velocity in X
      cpx #0 ; compare it to 0, to check if we need to flip the direction we are going (negative velocity)
      bne :+ ; skip if not the case
         eor #$FF ; xor all bits to inverse the velocity decimal, so instead of getting -0.99 for example you get -0.01 (how substraction works)
         clc ; clear carry for adding 1
         adc #1 ; add 1 to A to get the correct inversion
         sta players_velocity_decimal, Y ; stores correct decimal
         lda players_movement, Y ; loads player_movement
         ora #%00000010 ; flips the N bit bc now we are going negative 
         sta players_movement, Y ; restores it
         jmp skip_acceleration ; skip to end of acceleration
   : ; here if not 0 yet
      pha
      tya
      tax
      dec players_velocity, X ; deceases player_velocity (going slower)
      pla
: ; here always accept when player_velocity was 0 (read above)
   sta players_velocity_decimal, Y ; stores correct velocity decimal

skip_acceleration:

   lda players_movement, Y ; loads player_movement to check if we are going down or up
   lsr ; twice to get N into carry 
   lsr ; "  "
   bcc :++ ; branches if its not negative aka going up (N = 0)
      
      ; GOING DOWN

      lda players_y_decimal, Y ; loads player_y_decimal into A
      clc ; clears carry for addition
      adc players_velocity_decimal, Y ; adds the velocity decimal to the players decimal
      sta players_y_decimal, Y ; stores the updated player decimal

      lda players_y, Y ; loads player_y into A
      adc players_velocity, Y ; adds the player veocity to the players y keeping in mind the carry of decimal overflow (down down)
      sta players_y, Y ; actually storing the updated player_y

      lda players_movement, Y ; loads player_movement into A
      ora #%00000001 ; sets the R bit on 1 bc we are moving relative to the screen
      sta players_movement, Y ; stores the updated player_movement

      lda players_y, Y ; load player_y into A
      cmp #240 ; compare player_y to 240
      bcc :+ ; if player_y is less than 240, branch to end
         sty died_player
         jsr end_game ; if player_y is more than 240, call end_game, meaing you died
         jmp skip_velocity

   : ; no game ending
      jmp skip_velocity ; skips to the end of velocity

: ; here if going up
   lda game_info
   and #%00000100
   cmp #%00000100
   beq :+
      lda players_y, Y ; load player y into A
      cmp #START_SCROLL_ON_Y ; compares it to the start scrolling value
      bcc scroll_up ; branches if not moving relative to screen anymore
          jmp :++
   :
      lda players_y, Y ; load player y into A
      cmp #START_SCROLL_ON_Y_2 ; compares it to the start scrolling value
      bcc scroll_up ; branches if not moving relative to screen anymore
   :

      ; GOING UP RELATIVE

      lda players_y_decimal, Y ; load players decimal into A
      sec ; sec carry for substraction
      sbc players_velocity_decimal, Y ; substract the velocity decimal
      sta players_y_decimal, Y ; stores the updated player decimal

      lda players_y, Y ; loads the players y pos
      sbc players_velocity, Y ; substracts the velocity from the player to go UP
      sta players_y, Y ; stores the updated y pos

      lda players_movement, Y ; loads player_movement into A 
      ora #%00000001 ; sets R to 1 bc we are going up relative
      sta players_movement, Y ; stores the updated player_movement

      jmp skip_velocity ; skips to the end of velocity

scroll_up: ; here if not moving relative aka the screen is scrolling

      ; GOING UP WITH SCROLLING

      lda players_y_decimal, Y ; load players decimal into A
      sec ; sec carry for substraction
      sbc players_velocity_decimal, Y ; substract the velocity decimal
      sta players_y_decimal, Y ; stores the updated player decimal

      lda scroll_y ; loads scroll_y
      sbc players_velocity, Y ; substracts the velocity from the scroll, meaning going up
      
      bcs :+++ ; branches if carry is still set meaning an underflow didn't happen
         ; scroll_y goes under 0 so need to reset to 239 instead of of 255
         
         sec ; set carry for sbc
         sbc #16 ; substracts 16 to get to 239, this keeps in mind if the value was 254, the new value willa also be 238
         pha ; stores the updated scroll_y in stack for safe keeping, we need A for other stuff
         lda players_movement, Y ; loads player_movement into A
         ora #%00001000 ; turn A bit on, telling the function scroll_behaviour in vblank to switch from what nametable the scroll_y is added from
         sta players_movement, Y ; stores updated player_movement

         lda game_info ; loads game_info
         and #%00000100 ; masks the T bit (two player)
         cmp #%00000100
         bne :++; branches if equal to 0 meaning its single player
            lda current_player_logic ; gets the current player
            cmp #1 ; checks if its player 2 (index 1)
            beq :+ ; branches if so
               lda players_y + 1 ; loads in player 2 y position to push them down by the scroll amount
               sec ; set carry for substraction
               sbc #16 ; substacts 16 for correction nametable switching
               sta players_y + 1 ; stores updated player 2 y
               jmp :++
            : ; player 2 logic
               lda players_y ; loads in player 1 y position to push them down by the scroll amount
               sec ; set carry for substraction
               sbc #16 ; substacts 16 for correction nametable switching
               sta players_y ; stores updated player 1 y

      : ; here to skip to end of scroll difference stuff

         lda #1 ; load 1 into A
		   sta enemies_did_nametable_change ;this is needed because i need to also subtract some movement from them enemies
         pla ; retrieves the scroll_y from stack back into A
:
      ldx scroll_y ; loads old scroll_y into X for later compare 

      sta scroll_y ; stores the updated scroll_y

      cpx scroll_y ; compares the old scroll_y with the new one to see if we scrolled one up
      beq end_handled_scroll_up ; branches if we did not scroll up
         txa ; transfers X to A (the old scroll_y)
         sec ; set carry for substraction
         sbc scroll_y ; substracts the new scroll_y from it so you have the difference
         bcs :+ ; if not going from 0 -> 255 (so no negative overflow)
            ;; in case of overflow (now negative number), add 240 to it 240 = height in pixels (0-239) ; e.g.: 1-239 + 240 = 2 (correct distance between)
            pha
            clc ; clear carry before addition
            adc #240 ; now we have correct distance between ; yes 240 and not 239
            sta correct_amount_scrolled
            pla
            jmp :++
         :
         sta correct_amount_scrolled
         :
         sta temp_zp_byte2 ; stores it in temp_zp_byte2 to use

         lda game_info ; loads game_info
         and #%00000100 ; masks the T bit (two player)
         cmp #%00000100
         bne :++; branches if equal to 0 meaning its single player
            lda current_player_logic ; gets the current player
            cmp #1 ; checks if its player 2 (index 1)
            beq :+ ; branches if so
               lda players_y + 1 ; loads in player 2 y position to push them down by the scroll amount
               clc ; clear carry for addition
               adc temp_zp_byte2 ; adds the scroll_y difference
               sta players_y + 1 ; stores updated player 2 y
               jmp :++
            : ; player 2 logic
               lda players_y ; loads in player 1 y position to push them down by the scroll amount
               clc ; clear carry for addition
               adc temp_zp_byte2 ; adds the scroll_y difference
               sta players_y ; stores updated player 1 y
      : ; here to skip to end of scroll difference stuff

         ;This is needed for 2 player mode, otherwise problems!!!
         lda game_info ; load game_info into A
         and #%00100000 ;Check whether the game has ended
         cmp #%00100000 
         beq end_handled_scroll_up ;If game is ended do not reload the rows
            jsr add_score ; calls function to add the score according to the scroll_y increasing
            jsr update_new_platform_runtime ; update new platform in nametable per 8 pixels scrolled
            lda correct_amount_scrolled
            sta temp_zp_byte2
            jsr scroll_moving_platforms
            jsr randomly_add_moving_platform
end_handled_scroll_up: ; here to skip the scroll difference stuff

      lda players_movement, Y ; loads player_movement into A
      and #%11111110 ; sets R to 0 bc we are NOT moving relative to the screen
      sta players_movement, Y ; stores the updated player_movement

      jmp skip_velocity ; skips to the end of velocity

skip_velocity: 
   rts

.endproc

.proc update_player_horizontal_movement

   ldx current_player_logic
   lda input_buffers, X ; loads correct input_buffer into A
   and #PAD_LEFT ; does an and to get only the value if PAD_LEFT
   cmp #PAD_LEFT ; checks if PAD_LEFT bit was actually pressed
   bne check_right_movement ; jumps to next : if not pressed
      lda players_movement, X ;Load the player movement
      and #%00000100 ;Check if the player was already going left
      cmp #%00000100
      beq move_player_left ;If it was already going left, dont change the flip
         cpx #0 ; check wether it flip first or second player
         bne :+ ; "  "
         lda #<(oam + (8 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress ;Store
         lda #>(oam + (8 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress + 1 ;Store
         jmp :++
      :
         lda #<(oam + (12 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress ;Store
         lda #>(oam + (12 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress + 1 ;Store
   :
      jsr horizontal_flip_4_sprite ;Flip sprite
      ldx current_player_logic

   move_player_left:
      dec players_x, X ; decreases the x position if pressed
      dec players_x, X ; decreases the x position if pressed
      lda players_movement, X ; load player_movement into A
      ora #%00000100 ; set L to 1 (player is moving left)
      sta players_movement, X ; store new player_movement

check_right_movement:

   lda input_buffers, X ; loads correct input_buffer into A
   and #PAD_RIGHT ; does an and to get only the value if PAD_RIGHT
   cmp #PAD_RIGHT ; checks if PAD_RIGHT bit was actually pressed
   bne end ; jumps to next : if not pressed
      lda players_movement, X 
      and #%00000100 ;Check if the player was already going right
      cmp #%00000100 ;Load the player movement
      bne move_player_right ;If it was already going right, dont change the flip
      cpx #0
      bne :+
         lda #<(oam + (8 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress ;Store
         lda #>(oam + (8 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress + 1 ;Store
         jmp :++
      :
         lda #<(oam + (12 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress ;Store
         lda #>(oam + (12 * 4) + 0) ;Load the low byte of the first sprite of the character
         sta oam_sprites_horizontal_flip_adress + 1 ;Store
   :
      jsr horizontal_flip_4_sprite ;Flip sprite
      ldx current_player_logic

      move_player_right:
      inc players_x, X ; increases the x position if pressed
      inc players_x, X ; increases the x position if pressed
      lda players_movement, X ; load player_movement into A
      and #%11111011 ; set L to 0 (player is moving right)
      sta players_movement, X ; store new player_movement

end:
   rts

.endproc

.proc update_player_sprite

   ldx current_player_logic
   cpx #0
   bne :+
      ldy #(8 * 4) ; the start of player 1 sprites
      jmp :++
   :
      ldy #(12 * 4) ; the start of player 2 sprites
:
   clc ; clear carry to not mess up calculations
   ; top left of the player's sprite
   ; set sprite Y
 	lda players_y, X
   adc #0
 	sta oam, y
   iny
   iny
   iny
   ; set sprite X
 	lda players_x, X
   adc #0
 	sta oam, y
   iny

   clc ; clear carry to not mess up calculations
   ; top right of the player's sprite
   ; set sprite Y
 	lda players_y, X
   adc #0
 	sta oam, y
   iny
   iny
   iny
   ; set sprite X
 	lda players_x, X
   adc #8
 	sta oam, y
   iny

   clc ; clear carry to not mess up calculations
   ; bottom left of the player's sprite
   ; set sprite Y
  	lda players_y, X
   adc #8
 	sta oam, y
   iny
   iny
   iny
   ; set sprite X
 	lda players_x, X
   adc #0
 	sta oam, y
   iny

   clc ; clear carry to not mess up calculations
   ; bottom right of the player's sprite
   ; set sprite Y
  	lda players_y, X
   adc #8
 	sta oam, y
   iny
   iny
   iny
   ; set sprite X
 	lda players_x, X
   adc #8
 	sta oam, y
   iny

   rts
.endproc

.proc update_player_jump

   ldx current_player_logic
   lda players_movement, X
   lsr
   lsr
   bcc end

   jsr get_player_collision ; call this function to store if there is collision in the carry
   pla
   bcc end ; if carry is not set, there was no collision, so skip jumping
      jsr player_jump

end:
   rts
.endproc

.proc player_jump
   cmp #PLATFORM_TYPE_TRAMPOLINE
   bne :+
      lda #PLAYER_TRAMPOLINE_JUMP_SOUND_INDEX ; load player trampoline jump sound index into A
      pha ; push into onto the stack
      lda #6 ; jump velocity on trampoline
      jmp :++
   : 
      lda #PLAYER_JUMP_SOUND_INDEX ; load player jump sound index into A
      pha ; push into onto the stack
	   lda #3 ; jump velocity normal
   :

   ldx current_player_logic ; loads current player logic in X

	sta players_velocity, X ; sets player velocity to correct value 3 or 6
	lda #0 ; load 0 in A
	sta players_velocity_decimal, X ; sets the ddecimal to 0
	lda players_movement, X ; loads player movement
	and #%11111101 ; sets the N bit to 0 velocity is not negative
   ora #%00010000 ; sets the J bit to 1, to tell the animation to start the timer
	sta players_movement, X ; stores updated

   cpx #0 ; compares X to 0, check if player 1 or 2
   bne player2 ; branches if player 2
      lda players_movement ; loads the first player movement
      and #%00000100 ; masks the L but to see if going left or right, important to load/change the correct sprites
      bne :+ ; branches if not looking Left
         ldy #((10 * 4) + 1) ; load into Y the correct number to get the bottom left of player 1
         lda #8 ; loads sprite 2 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((11 * 4) + 1) ; load into Y the correct number to get the bottom right of player 1
         lda #9 ; loads sprite 3 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
         jmp :++ ; skips over right looking logic
      :
         ; slightly different bc player is looking to other side
         ldy #((10 * 4) + 1) ; load into Y the correct number to get the bottom left of player 1
         lda #9 ; loads sprite 3 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((11 * 4) + 1) ; load into Y the correct number to get the bottom right of player 1
         lda #8 ; loads sprite 2 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
      :
      jmp end_sprite_change
   player2:
      lda players_movement + 1; loads the first player movement
      and #%00000100 ; masks the L but to see if going left or right, important to load/change the correct sprites
      bne :+ ; branches if not looking Left
         ldy #((14 * 4) + 1) ; load into Y the correct number to get the bottom left of player 2
         lda #8 ; loads sprite 2 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((15 * 4) + 1) ; load into Y the correct number to get the bottom right of player 2
         lda #9 ; loads sprite 3 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
         jmp :++ ; skips over right looking logic
      :
         ; slightly different bc player is looking to other side
         ldy #((14 * 4) + 1) ; load into Y the correct number to get the bottom left of player 2
         lda #9 ; loads sprite 3 (the normal legs, left size)
 	      sta oam, y ; stores it in the right oam
         ldy #((15 * 4) + 1) ; load into Y the correct number to get the bottom right of player 2
         lda #8 ; loads sprite 2 (the normal legs, right side)
         sta oam, y ; stores it in the right oam
      :
   end_sprite_change:

   ldx current_player_logic

   ldy current_player_logic
   lda players_x, y
   sta temp_zp_byte1
   lda players_y, Y
   sta temp_zp_byte0
   jsr spawn_particles

play_jump_sound:
   ; lda #PLAYER_JUMP_SOUND_INDEX
   pla
   ldx #SOUND_CHANNEL0
   jsr play_sfx

	rts

.endproc

;; Stores if player has collided with a platform in the CARRY!
.proc get_player_collision

   ldy current_player_logic

   ;; constants
   PLATFORM_WIDTH = 24 ; platform width in pixels (3 tiles, so 8 * 3 = 24)

   lda players_movement, y ; load player_movement into A
   and #%01111111 ; reset S to 0
   sta players_movement, y ; store changed player_movement

   clc ; clear carry
   lda players_y, Y ; load player_y into A
   adc #16 ; add 16 to player_y to get player's bottom position
   clc ; clear carry
   adc scroll_y ; add the scroll_y to player_y to get the player's world position
   sta temp_zp_byte0 ; store player world y position into temp_zp_byte0
   bcc :+ ; if carry is clear, branch to next :
      clc ; clear carry
      adc #16 ; add 16 if overflown (256 - 240 = 16 <- these are the lost pixels, when overflowing)
      sta temp_zp_byte0 ; store player world y position into temp_zp_byte0

      lda players_movement, Y ; load player_movement into A
      ora #%10000000 ; set S to 1
      sta players_movement, Y ; store changed player_movement

      jmp :++
   :
      cmp #240 ; compare player world y to 240
      bmi :+ ; if player world y is less than 240 branch to next :
         ; otherwise player world y is more than 240
         sec ; set carry for subtraction
         sbc #240 ; subtract 240
         sta temp_zp_byte0 ; store player world y position into temp_zp_byte0
         
         lda players_movement, Y ; load player_movement into A
         ora #%10000000 ; set S to 1
         sta players_movement, Y ; store changed player_movement
   :

   jsr get_platform_index_at_y ; call this function to get the platform index at the player's position!
   lda temp_zp_byte0 ; load the platform index from temp_zp_byte0
   tax ; and put it into the X register

   jsr get_player_nametable_y ; call this function to get the player's nametable
   lda temp_zp_byte2 ; load the nametable y from temp_zp_byte2 Got  this value from the function get_player_nametable_y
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

   lda temp_zp_byte0 ; load platform stored in temp_zp_byte0
   and #%01100000 ; get only the second T in A
   cmp #PLATFORM_TYPE_TRANSPARENT
   beq no_collision ; if platform is transperent, branch to no collision
   
   ;following in case not transparent platform
   lda temp_zp_byte0
   and #%01100000 ; get only the second T in A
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
   cmp players_x, Y ; compare to player_x
   bpl :+ ; branch to next : if platform x is bigger than player x (platform is to the right)
      ; else the platform is to the left of the player
      clc ; clear carry
      lda players_x, Y ; load player_x into A
      sbc temp_zp_byte0 ; subtract platform x stored in temp_zp_byte0 to get absolute x difference
      cmp #PLATFORM_WIDTH ; compare to platform width when the platform is to the left
      bmi collision ; branch to collision if x difference is less than the platform's width
      pla ; get rid of stack entry keeping track of type platform
      jmp no_collision ; otherwise jump to no collision
   :
      ; platform is right to the player
      clc ; clear carry
      lda temp_zp_byte0 ; load platform x that is stored in temp_zp_byte0 into A
      sbc players_x, Y ; subtract player_x to get absolute x difference
      cmp #PLAYER_WIDTH ; compare to player width when the platform is to the right
      bmi collision ; branch to collision if x difference is less than the player's width
      pla ; get rid of stack entry keeping track of type platform
      jmp no_collision ; otherwise jump to no collision

collision:
   pla ; get Type collideable platform back
   sta temp_zp_byte0
   cmp #PLATFORM_TYPE_CLOUD
   bne :+
      ;; in case platform is of type cloud (T2 == 1)
      ; KEEP IN MIND: has arguments X = row, temp_zp_byte2 = nametable (like they were set up for the previous part of this collision function)
      jsr collide_with_cloud_platform
   :
   
   pla
   sta return_address
   pla
   sta return_address + 1
   
   lda temp_zp_byte0
   pha

   lda return_address + 1
   pha
   lda return_address
   pha

   sec ; set carry (carry = 1 means there is collision)
   rts
no_collision:
   ; in case no collision from nametable platforms happened
   ; check collision with moving platforms
   jsr collided_with_moving_platform

   pla
   sta return_address
   pla
   sta return_address + 1
   
   lda #0
   pha

   lda return_address + 1
   pha
   lda return_address
   pha
   ;clc
   ; no need to set or clear carry, collided_with_moving_platform already does this

   rts

.endproc


; Stores y of the nametable that the player is on into temp_zp_byte2
.proc get_player_nametable_y

   ldy current_player_logic

   lda players_movement, Y ; load player_movement into A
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

   ;; checking that the A flag is not set (meaning on next frame the nametables visually switch, that is when the code logic is now (at next frame))
   lda players_movement ; loads player_movement into A 
   and #%00001000 ; to check if the A bit is on or off
   cmp #%00001000
   beq :+ ; branches of A is off, meaning no nametable scroll_y adding switch needs to happen
      lda players_movement + 1 ; loads player_movement into A 
      and #%00001000 ; to check if the A bit is on or off
      cmp #%00001000
      bne a_not_set
   :
      ; in case an A flag is set
      lda temp_zp_byte2
      bne :+
         ; in case nt == 0
         lda #1
         sta temp_zp_byte2
         jmp a_not_set ; a was in fact set but i need to jump there regardless
      :
         ; in case nt == 1
         lda #0
         sta temp_zp_byte2
   a_not_set:

end:
   rts

.endproc