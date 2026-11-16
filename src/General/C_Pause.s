.proc pause_player_input
    ; lda input_buffer ; load the input into A
    ; and #PAD_SELECT ; apply PAD_SELECT as a mask
    ; cmp #PAD_SELECT ; compare it to PAD_SELECT
    ; bne :+ ; if it's not equal, Select wasn't pressed
	; 	lda game_info
	; 	ora #%00000001
	; 	sta game_info
	; 	jsr draw_pause_sprite
	; :
    lda input_buffer ; load the input into A
    and #PAD_START ; apply PAD_START as a mask
    cmp #PAD_START ; compare it to PAD_START
    bne notPressed ; if it's not equal, Start wasn't pressed
		lda game_info ; load game_info into A
		lsr ; but B into carry
		bcs end

		lsr ; put P into carry
		bcs :+
			jsr draw_pause_sprite
			jmp :++
		:
			jsr hide_pause_sprite
		:

		lda game_info
		eor #%00000010
		ora #%00000001
		sta game_info

		jmp end
notPressed:
	lda game_info
	and #%11111110
	sta game_info
end:
	rts
.endproc

.proc draw_pause_sprite
	lda #PAUSE_SPRITE_OAM_ADDRESS
	clc
	adc #PAUSE_SPRITE_OAM_ADDRESS
	clc
	adc #PAUSE_SPRITE_OAM_ADDRESS
	clc
	adc #PAUSE_SPRITE_OAM_ADDRESS
	tax

   	; set sprite Y
 	lda #PAUSE_SPRITE_Y
 	sta oam + 0, X
    ; set sprite X
 	lda #PAUSE_SPRITE_X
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
	lda #PAUSE_SPRITE_OAM_ADDRESS
	clc
	adc #PAUSE_SPRITE_OAM_ADDRESS
	clc
	adc #PAUSE_SPRITE_OAM_ADDRESS
	clc
	adc #PAUSE_SPRITE_OAM_ADDRESS
	tax

   	; set sprite Y
 	lda #$FF
 	sta oam + 0, X
	
	rts
.endproc