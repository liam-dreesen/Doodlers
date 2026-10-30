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
	
	dec scroll_y
	lda scroll_y
	cmp #255
	bne continue_from_scroll
	lda #239
	sta scroll_y

continue_from_scroll:

endLoop:
 	lda #1
 	sta nmi_ready
 	jmp mainloop


.endproc