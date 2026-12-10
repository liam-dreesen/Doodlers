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
; ASK - put all the code here into a function in mainloop_functions like called mainloop_code, to reduce code in this file
; in that regard if yes, maybe consider not heaving the mainloop.s, start.s and VBlank.s, put that into NESJump.s,
; have at the start if the _functions.s files a (or more then 1) function(s) that have all the code for that file, cleaner imo

; ---------- START CODE ----------

	; sound
	jsr famistudio_update
    jsr input_buffer_setup ; calls the function that gets the controller input

	; Check if on start screen
    lda game_info ; load game_info into A
    asl ; shift left to get S into the carry
	bcc :+
		; ----- START SCREEN CODE -----
		jsr update_start_screen
		jmp endLoop
	:
    
	; Check if on end screen
    asl ; shift left to get s into the carry
    asl ; shift left to get E into the carry
    bcc :+
		; ----- END SCREEN CODE -----
		jsr update_end_screen
		jmp endLoop
	:

	; ----- GAMEPLAY LOOP CODE -----

	; jsr draw_counter ; uncomment if you want to see the debug counter

	jsr check_pause_player_input ; call pause_player_input
	lda game_info ; load game_info into A
	lsr ; shift right to get B into carry
	lsr ; shift right to get P into carry
	bcs endLoop ; if P is 0, the game is paused so branch to endLoop
	
	jsr handle_enemy_sound

	jsr update_score ; update the score
	
	jsr store_previous_scroll ;Needs to be at top
	jsr check_activate_start_screen ;This goes to start screem if B is pressed ; ASK
	jsr handle_enemy_spawn
	jsr update_x_pos_moving_platforms

	jsr update_players
	jsr enemy_update
	jsr update_particles

; ---------- END CODE ----------

; ---------- END CODE ----------

endLoop:
	lda nmi_ready ;This keeps it if 2 is put in, it stays at 2. IMPORTANT
	cmp #2
		beq end
 		lda #1
 		sta nmi_ready
end:
 	jmp mainloop

.endproc