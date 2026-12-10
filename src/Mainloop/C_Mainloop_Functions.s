;*****************************************************************
; Functions
;*****************************************************************

	;call this function to start gameplay loop
.proc start_gameplay_loop
   lda game_info
   and #%00001100
	sta game_info ; store changes into game_info


	;Tells the game to draw all the platforms
	lda #2
	sta nmi_ready

	;CODE THAT NEEDS TO HAPPEN EVERY TIME THE GAME STARTS HERE!!!!!!!!

   ; clear sound channels
   ldx #SOUND_CHANNEL0
   jsr famistudio_sfx_clear_channel
   ldx #SOUND_CHANNEL1
   jsr famistudio_sfx_clear_channel
   ldx #SOUND_CHANNEL2
   jsr famistudio_sfx_clear_channel
   ldx #SOUND_CHANNEL3
   jsr famistudio_sfx_clear_channel
   
   lda game_info ; load game_info in A
   and #%00001000 ; masks the M bit to see if muted
   cmp #%00001000 ; "  "
   beq :+ ; skips starting music if muted bit is 1

   lda #GAMELOOP_MUSIC_INDEX
   jsr play_music

:

	jsr intialize_random_number
   jsr intialize_specific_RAM_start_values
	jsr reset_enemies
   jsr randomize_moving_platforms_x_direction
   jsr load_players_sprite

	ldy #0 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
	jsr randomize_platform_arrays

	ldy #1 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
	jsr randomize_platform_arrays

	;; player setup for both players.
	; set player's start position
	lda #80
	sta players_x
   lda #(255 - 16 - 80) ; its 80 from the right side (with the width of the player in mind(16))
   sta players_x + 1
	lda #200 ; DON'T PUT TO 0 TO AVOID PHYSICS GLITCHES!
	sta players_y
	sta players_y + 1
   lda #0 ; puts the decimal point to 0 aswell
   sta players_y_decimal
   sta players_y_decimal + 1

   ;set players start velocity 
   lda #3
   sta players_velocity
   sta players_velocity + 1
   lda #0
   sta players_velocity_decimal
   sta players_velocity_decimal + 1

	; set player movement info
	lda #%00000001 ; R = 1 (player will move relative to the screen), U = 1 (player will move up)
	sta players_movement
	sta players_movement + 1

	; reset score
   lda #0
	sta score
	sta score + 1

	rts
.endproc

;; !!! HOW TO USE !!!
;; Put the world y position into temp_zp_byte0 before calling this function!!!
;; Index of the platform on this world y position will be pushed to stack and can be pulled after this function was called
;; !!!!!!!! IMPORTANT: THIS FUNCTION IS REUSED FOR PLATFROM REFRESHING, PLS KEEP IN THIS IN MIND IN CASE YOU CHANGE IT !!!!!!!
.proc get_platform_index_at_y

   lda temp_zp_byte0 ; load platform's world y position from temp_zp_byte0

   ; bit shift right 3 times to divide by 8 (2 ^ 3 = 8)
   lsr ; bit shift right to divide by 2 (total division = 2)
   lsr ; bit shift right to divide by 2 again (total division = 4)
   lsr ; bit shift right to divide by 2 again (total division = 8)
   
   sta temp_zp_byte0 ; store platform's index in temp_zp_byte0

   rts ; return from this subroutine

.endproc
