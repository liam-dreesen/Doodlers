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

	;START CODE
	lda PPU_CONTROL
	lda #$20
	sta PPU_ADDRESS
	lda #$00
	sta PPU_ADDRESS
	lda #$21
	sta PPU_DATA
	sta PPU_DATA
	sta PPU_DATA
    
    
.endproc