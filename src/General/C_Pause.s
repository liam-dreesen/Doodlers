.proc check_pause_player_input

	lda old_input_buffers ; load the old input buffer to see if its the first frame that this button is pressed 
    eor #$FF ; xor every bit to inverse for logic
    and input_buffers ; and it with with the current input, now everything that was not pressed previeous frame and now is pressed is 1
    and #PAD_START ; apply PAD_START as a mask
    cmp #PAD_START ; compare it to PAD_START
    bne end ; if it's not equal, Start wasn't pressed

		lda game_info ; load game_info into A
		eor #%00000010 ; toggle P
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

end:
	rts

.endproc

.proc draw_pause_sprite
	; load PAUSE_SPRITE_OAM_INDEX and do * 4
	lda #PAUSE_SPRITE_OAM_INDEX ; load PAUSE_SPRITE_OAM_INDEX into A
	asl ; x2
	asl ; x2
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
	; load PAUSE_SPRITE_OAM_INDEX and do * 4
	lda #PAUSE_SPRITE_OAM_INDEX ; load PAUSE_SPRITE_OAM_INDEX into A
	asl ; x2
	asl ; x2
	tax ; put PAUSE_SPRITE_OAM_INDEX * 4 from A to X

   	; set sprite Y
 	lda #$FF ; load $FF to hide the sprite
 	sta oam + 0, X
	
	rts
.endproc