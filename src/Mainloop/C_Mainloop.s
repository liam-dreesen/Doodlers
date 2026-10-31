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

	;This decides whether to use the start screen or the gameplay loop
	lda is_at_start_screen
	beq update_code
		;START SCREEN CODE HERE
		jmp endLoop

update_code: 
    ;GAMEPLAY LOOP Code here
	jsr update_player
	
	dec scroll_y ; deceases the value in scroll_y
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