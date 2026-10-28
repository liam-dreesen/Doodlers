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
	

endLoop:
 	lda #1
 	sta nmi_ready
 	jmp mainloop


.endproc