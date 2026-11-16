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

    ;Code here

	;; uncomment this line to show the counter
	; jsr draw_counter

    jsr input_buffer_setup ; calls the function that gets the controller input

    ;Code here
	;This decides whether to use the start screen or the gameplay loop
	lda is_at_start_screen
	beq update_code
		;START SCREEN CODE HERE
		jsr update_random_seed_start_screen ;Updates the random seed based on the frames
		jsr start_gameplay_loop_player_input ;This goes to gameplay loop if A is pressed
		jmp endLoop

	;GAMEPLAY LOOP CODE HERE
update_code:

	jsr start_start_screen_player_input ;This goes to start screem if B is pressed

continue_update_player:

	jsr update_player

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