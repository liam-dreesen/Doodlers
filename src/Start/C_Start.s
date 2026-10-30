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
    jsr intialize_random_number

	;test setting all platforms to a set value (ATTXXXXX)
	lda #%10011101 ; setting platforms XXXXX pos clamped between [00000, 11101] (inclusive) (from left to right)
	ldx #0
setup_platform_nt1_loop:
	sta platform_array_nametable_1, x; setting the (ATTXXXXX) to all the platforms in the array, by incrementing x
	inx
	cpx #AMOUNT_PLATFORMS_PER_NAMETABLE; seeing if x has not hit 30 yet -> yes -> set N = 1
	bne setup_platform_nt1_loop

	lda #%10010001 ; setting platforms XXXXX pos clamped between [00000, 11101] (inclusive) (from left to right)
	ldx #0
setup_platform_nt2_loop: ;same for nametable 2
	sta platform_array_nametable_2, x; setting the (ATTXXXXX) to all the platforms in the array, by incrementing x
	inx
	cpx #AMOUNT_PLATFORMS_PER_NAMETABLE; seeing if x has not hit 30 yet -> yes -> set N = 1
	bne setup_platform_nt2_loop

	lda #2
	sta nmi_ready; -> put ppu rendering off for the heavy nametable update in the beginning of the game
	
    
.endproc