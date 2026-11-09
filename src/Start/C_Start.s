;*****************************************************************
; CODE
;***************************************************************** 
 
.segment "CODE"
.proc start


 	ldx #0
paletteloop:
	lda default_palette, x
	sta palette, x
	inx
	cpx #32
	bcc paletteloop

	lda #2
	sta nmi_ready; -> put ppu rendering off for the heavy nametable update in the beginning of the game
	
    
.endproc