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
	sty last_y_pos_prev_platform ; also here initialize last_y_pos to 0 ; why here? because saves me an instruction
	jsr randomize_platform_arrays

	ldy #1 ; Y argument (0 ? nt1 : nt2) | (nt = nametable)
	jsr randomize_platform_arrays


	;; player setup
	; set player's start position
	lda #120
	sta player_x
	lda #150 ; DON'T PUT TO 0 TO AVOID PHYSICS GLITCHES!
	sta player_y
	; set player movement info
	lda #%00000001 ; R = 1 (player will move relative to the screen), U = 0 (player will not move up, so it will move down)
	sta player_movement
	; load the player's sprite to OAM
	jsr load_player_sprite


	lda #2
	sta nmi_ready; -> put ppu rendering off for the heavy nametable update in the beginning of the game
	
    
.endproc