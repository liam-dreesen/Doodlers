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

	jsr pause_player_input ; call pause_player_input
	lda game_info ; load game_info into A
	lsr ; shift right to get B into carry
	lsr ; shift right to get P into carry
	bcs endLoop ; if P is 0, the game is paused so branch to endLoop

	jsr update_score ; update the score
	
	jsr store_previous_scroll ;Needs to be at top
	jsr start_start_screen_player_input ;This goes to start screem if B is pressed
	jsr spawn_enemy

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
		lda #1
		sta enemies_did_nametable_change ;this is needed because i need to also subtract some movement from them

continue_from_scroll:
jsr enemy_update

endLoop:
	lda nmi_ready ;This keeps it if 2 is put in, it stays at 2. IMPORTANT
	cmp #2
		beq end
 		lda #1
 		sta nmi_ready
end:
 	jmp mainloop

.endproc