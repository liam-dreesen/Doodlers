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

	ldy #0 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
	jsr randomize_platform_arrays

	ldy #1 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
	jsr randomize_platform_arrays


	jmp :+
	;; player setup
	; set player's start position
	lda #120
	sta player_x
	lda #150 ; DON'T PUT TO 0 TO AVOID PHYSICS GLITCHES!
	sta player_y
	; set initial y velocity
	lda #1
	sta player_vel_y
	; load the player's sprite to OAM
	jsr load_player_sprite
	:

	lda #2
	sta nmi_ready; -> put ppu rendering off for the heavy nametable update in the beginning of the game
	
    
.endproc