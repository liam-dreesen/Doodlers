;*****************************************************************
; CODE
;***************************************************************** 
 
.segment "CODE"
.proc start

	jsr intialize_specific_RAM_start_values ; setting up specific ram addresses with their needed start values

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