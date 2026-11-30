.proc pause_player_input
    lda input_buffers ; load the input into A
    and #PAD_START ; apply PAD_START as a mask
    cmp #PAD_START ; compare it to PAD_START
    bne notPressed ; if it's not equal, Start wasn't pressed
		lda game_info ; load game_info into A
		lsr ; shift right to get B into carry
		bcs end ; if B is 1, pause button was already pressed, so end the input

		lda game_info ; load game_info into A
		eor #%00000010 ; toggle P
		ora #%00000001 ; set B to 1
		sta game_info ; load changes into game_info

		lda game_info ; load game_info into A
		lsr
		lsr ; shift right to get P into carry
		bcc :+ ; if carry is set (P = 1), jump to next :
			; P is 1, so the game is paused
			jsr draw_pause_sprite ; draw the pause sprite, beacause the game just paused
			
			lda #1 ; load 1 to pause the music
			jsr famistudio_music_pause ; set the music to pause state stored in A (A = 1, so pause the music)

			jmp :++ ; jump to 2nd next : to skip hiding
		:
			; P is 0, so the game is unpaused
			jsr hide_pause_sprite ; hide the pause sprite, beacause the game just unpaused

			lda #0 ; load 0 to unpause the music
			jsr famistudio_music_pause ; set the music to pause state stored in A (A = 0, so unpause the music)
		:

		jmp end ; jump to end
notPressed:
	lda game_info ; load game_info into A
	and #%11111110 ; set B to 0
	sta game_info ; load changes into game_info
end:
	rts
.endproc

.proc draw_pause_sprite
	; load PAUSE_SPRITE_OAM_ADDRESS and add it 3 more times to get PAUSE_SPRITE_OAM_ADDRESS * 4
	lda #PAUSE_SPRITE_OAM_ADDRESS ; load PAUSE_SPRITE_OAM_ADDRESS into A
	clc ; clear carry
	adc #PAUSE_SPRITE_OAM_ADDRESS ; add PAUSE_SPRITE_OAM_ADDRESS (total = PAUSE_SPRITE_OAM_ADDRESS * 2)
	clc ; clear carry
	adc #PAUSE_SPRITE_OAM_ADDRESS ; add PAUSE_SPRITE_OAM_ADDRESS (total = PAUSE_SPRITE_OAM_ADDRESS * 3)
	clc ; clear carry
	adc #PAUSE_SPRITE_OAM_ADDRESS ; add PAUSE_SPRITE_OAM_ADDRESS (total = PAUSE_SPRITE_OAM_ADDRESS * 4)
	tax ; put PAUSE_SPRITE_OAM_ADDRESS * 4 from A to X

   	; set sprite Y
 	; lda #PAUSE_SPRITE_Y
	lda players_y
	clc
	sbc #8
 	sta oam + 0, X
    ; set sprite X
 	; lda #PAUSE_SPRITE_X
	lda players_x
	clc
	adc #2
	sta oam + 3, X

	; set sprite tile
 	lda #PAUSE_SPRITE_TILE_INDEX
	sta oam + 1, X
	; set sprite palette
 	lda #PAUSE_SPRITE_PALETTE
	sta oam + 2, X
	
	rts
.endproc
.proc hide_pause_sprite
	; load PAUSE_SPRITE_OAM_ADDRESS and add it 3 more times to get PAUSE_SPRITE_OAM_ADDRESS * 4
	lda #PAUSE_SPRITE_OAM_ADDRESS ; load PAUSE_SPRITE_OAM_ADDRESS into A
	clc ; clear carry
	adc #PAUSE_SPRITE_OAM_ADDRESS ; add PAUSE_SPRITE_OAM_ADDRESS (total = PAUSE_SPRITE_OAM_ADDRESS * 2)
	clc ; clear carry
	adc #PAUSE_SPRITE_OAM_ADDRESS ; add PAUSE_SPRITE_OAM_ADDRESS (total = PAUSE_SPRITE_OAM_ADDRESS * 3)
	clc ; clear carry
	adc #PAUSE_SPRITE_OAM_ADDRESS ; add PAUSE_SPRITE_OAM_ADDRESS (total = PAUSE_SPRITE_OAM_ADDRESS * 4)
	tax ; put PAUSE_SPRITE_OAM_ADDRESS * 4 from A to X

   	; set sprite Y
 	lda #$FF ; load $FF to hide the sprite
 	sta oam + 0, X
	
	rts
.endproc