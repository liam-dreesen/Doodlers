;*****************************************************************
; CODE
;*****************************************************************

.segment "CODE"
.proc code


;One loop per vblanc
mainloop:
 	lda nmi_ready
 	cmp #0
 	bne mainloop


    jsr input_buffer_setup ; calls the function that gets the controller input

    ;Code here
	;This decides whether to use the start screen or the gameplay loop
	lda is_at_start_screen
	beq :+
		;START SCREEN CODE HERE
		jsr update_random_seed_start_screen ;Updates the random seed based on the frames
		jsr start_gameplay_loop_player_input ;This goes to gameplay loop if A is pressed
		jmp endLoop
	:
    
	lda end_screen_info
    lsr
    bcc update_code
		jsr update_end_screen

		jmp endLoop

	;GAMEPLAY LOOP CODE HERE
update_code:
	;; uncomment this line to show the debug counter
	; jsr draw_counter

	jsr update_score
	
	jsr start_start_screen_player_input ;This goes to start screem if B is pressed
	
	lda player_movement
	lsr ; shift right to get R in the carry
	bcs continue_update_player ; if R is 1, continue
		; else, change the scroll
    	dec scroll_y ; if moving is not relative (so dragging the screen), scroll up
		;;; runtime adding new random platform to nametable above current viewport
		jsr update_new_platform_runtime ; update new platform in nametable per 8 pixels scrolled



continue_update_player:
	jsr update_player
	; overflow condition in y direction for scroll_y
	lda scroll_y ; loads the value from scroll_y into A
	cmp #255 ; checks if there happened a overflow from 0 to 255 (negative overflow)
	bne continue_from_scroll ; skips if an overflow didn't happen
	lda #239 ; sets the biggest value that scroll_y can be as 239 (not 255 as screen is 240)
	sta scroll_y ; actually puts the value in scroll_y

continue_from_scroll:

endLoop:
	lda nmi_ready ;This keeps it if 2 is put in, it stays at 2. IMPORTANT
	cmp #2
		beq end
 		lda #1
 		sta nmi_ready
end:
 	jmp mainloop

.endproc


.proc start_gameplay_loop
    ;Tells the game we are in the gameplay loop, not at the start screen
    lda #0
    sta is_at_start_screen

    ;Tells the game to draw all the platforms
    lda #2
    sta nmi_ready

    ;CODE THAT NEEDS TO HAPPEN EVERY TIME THE GAME STARTS HERE!!!!!!!!
    jsr intialize_random_number

    ldy #0 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
    sty last_y_pos_prev_platform ; also here initialize last_y_pos to 0 ; why here? because saves me an instruction
    jsr randomize_platform_arrays

    ldy #1 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
    jsr randomize_platform_arrays

    ;; player setup
    ; set player's start position
    lda #120
    sta player_x
    lda #200 ; DON'T PUT TO 0 TO AVOID PHYSICS GLITCHES!
    sta player_y
    ; set player movement info
    lda #%00000011 ; R = 1 (player will move relative to the screen), U = 1 (player will move up)
    sta player_movement
    ; load the player's sprite to OAM
    jsr load_player_sprite

    ; reset score
    lda #0
    sta score
    sta score + 1

    rts
.endproc