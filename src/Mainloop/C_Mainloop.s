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

	jsr famistudio_update

    jsr input_buffer_setup ; calls the function that gets the controller input

    ;Code here
	;This decides whether to use the start screen or the gameplay loop
    lda game_info ; load game_info into A
    asl ; shift left to get S into the carry
	; beq :+
	bcc :+
		;START SCREEN CODE HERE
		jsr update_random_seed_start_screen ;Updates the random seed based on the frames
		jsr start_gameplay_loop_player_input ;This goes to gameplay loop if A is pressed
		jmp endLoop
	:
    
    asl ; shift left to get s into the carry
    asl ; shift left to get E into the carry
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
	jsr update_x_pos_moving_platforms

continue_update_player:

	jsr update_player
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