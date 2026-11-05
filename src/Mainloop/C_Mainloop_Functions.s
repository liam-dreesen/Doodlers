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


;;;; Summary:
;; updating platform bytes in nametable at runtime:
;; function will update the platforms in the platform_nametable_arrays and redraw them
;; in one single nametable row only, will be based on current y_scroll parameter (updated by player movement)
;; 
;; check: will keep a 'previous y changed' zp byte and checks if distance between current scroll_y and 'prev y changed' is bigger then 8 (TILE_HEIGHT) pixels
;; only then it will update the row ( to avoid updating a row each frame )
;;
;; Params: None
;; Return: None
;; Modifies:
;;    zp platform_array_nametable_1
;;    zp platform_array_nametable_2
;;    zp refresh_platforms_last_row
;;    zp last_y_scroll_value_on_refresh
;;    reg A, X, Y
;; Temp zp byte use: None
;; Reads:
;;    scroll_y: getting current scroll y value in pixels of viewport
;;    ppu_control_copy: second to last byte: to see which nametable is currently in use
;;    PLATFORM_REFRESH_ROW_Y_OFFSET: an offset above the current viewport at where the tiles are refreshed in rows, not pixels!!!!
;; Needs: zp RAM to be reset to #0 at startup
;;;; end

.proc update_new_platform_runtime

   ;; ppu control bit 6 has current nametable viewport is on (bits: [0-7])

   ;; check the difference between scroll
   lda scroll_y
   sec ; setting carry before subtraction
   sbc last_y_scroll_value_on_refresh ; subtract to see if difference is bigger then tile-height
   bvc :+ ; if not overflowing
      ;; in case of overflow (now negative number), basically take abs()
      eor #255 ; flipping bits to get it positive
      clc ; clear carry before addition
      adc #1 ; incrementing a by 1 to get correct difference between two y_scroll values
:
   sec ; setting carry before subtraction
   sbc #(TILE_HEIGHT-1) ; seeing if we scrolled an entire tile height up (-1 because 0 is flagged negative)
   bpl :+
      ;; in case we did not scroll 1 tile up, we just return
      rts
:
   ;; if we get here it means we scrolled up 1 tile, and we need to refresh
   lda scroll_y
   sta last_y_scroll_value_on_refresh

   inc refresh_platforms_last_row

   ;; setting up params for resetting platform in platforms_array_nt
   jsr create_random_number ; calling this before setting up the register parameters, so they don't get overwritten
   lda ppu_control_copy
   and #%00000010 ; only need the current nt
   tay ; y = param: current nt array that needs redrawing ( == 0 -> nt1 else -> nt2 )
   ldx refresh_platforms_last_row ; x = param -> current row/index that needs reloading
   lda random_number_lb ; a = param: random byte ; currently always making a new random number, could be optimized !! TODO
   jsr load_random_platform_in_array ; is a function that is reused from C_Start_Functions

   ;; end

   ;; setting up redrawing current nametable row
   ;; refresh_platform_param : -BNIIIII :
   ;;                                  B: is refreshing needed: (!= 0 ? yes : no)
   ;;                                  N: at what nametable: (== 0 ? nt1 : nt2)
   ;;                                  I: at what row? (just how int presented) [0 - 29] inclusive
   lda refresh_platforms_last_row ; get current row in A (will populate ---IIIII) in refresh_platform_param
   ora #%01000000 ; tell that refresh is needed: toggle B on
   cpy #0
   bne :+
      ; in case y = nametable2 used? is not 0 -> use nt2
      ora #%00100000 ; toggle nt2 on
:
   sta refresh_platform_param ; storing it inside the parameter for the vblanc platform refreshing to handle
   rts ; not forgetting it this time
.endproc

