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
	
	dec scroll_y ; deceases the value in scroll_y
	lda scroll_y ; loads the value from scroll_y into A
	cmp #255 ; checks if there happened a overflow from 0 to 255 (negative overflow)
	bne continue_from_scroll ; skips if an overflow didn't happen
	lda #239 ; sets the 
	sta scroll_y

continue_from_scroll:

endLoop:
 	lda #1
 	sta nmi_ready
 	jmp mainloop


.endproc