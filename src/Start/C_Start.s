;*****************************************************************
; CODE
;***************************************************************** 
 
.segment "CODE"
.proc start

	lda #0
	sta available_oam

	jsr intialize_specific_RAM_start_values ; setting up specific ram addresses with their needed start values
 	jsr put_palette_in_bss
	jsr initialize_enemy_sprites
	jsr initialize_moving_platforms
	jsr initialize_particles
	
	jsr init_apu
	jsr init_sfx

	lda #2
	sta nmi_ready; -> put ppu rendering off for the heavy nametable update in the beginning of the game
	
    
.endproc