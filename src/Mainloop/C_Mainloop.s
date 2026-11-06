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

	lda player_movement
	lsr ; shift right to get R in the carry
	bcs continue_update_player ; if R is 1, continue
		; else, change the scroll
    	; dec scroll_y ; if moving is not relative (so dragging the screen), scroll up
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
 	lda #1
 	sta nmi_ready
 	jmp mainloop


.endproc