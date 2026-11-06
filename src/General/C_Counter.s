.proc draw_counter
	;; constants
	COUNTER_Y = 10 ; counter y position
	COUNTER_X = 100 ; counter x position
	COUNTER_OAM_ADDRESS = $10 ; counter sprites oam adresses
	NUMBERS_START = $10 ; numbers tile indecies start
	COUNTER_PALETTE = 1 ; palette used for the counter

	clc ; clear carry to not mess up calculations

	; load COUNTER_OAM_ADDRESS into A and add it 3 more time to achieve COUNTER_OAM_ADDRESS * 4
	; COUNTER_OAM_ADDRESS * 4 is the OAM address of the first hex digit
	lda #COUNTER_OAM_ADDRESS ; load COUNTER_OAM_ADDRESS into A 
	clc ; clear carry
	adc #COUNTER_OAM_ADDRESS ; add COUNTER_OAM_ADDRESS to A (current value = COUNTER_OAM_ADDRESS * 2)
	clc ; clear carry
	adc #COUNTER_OAM_ADDRESS ; add COUNTER_OAM_ADDRESS to A (current value = COUNTER_OAM_ADDRESS * 3)
	clc ; clear carry
	adc #COUNTER_OAM_ADDRESS ; add COUNTER_OAM_ADDRESS to A (current value = COUNTER_OAM_ADDRESS * 4)
	sta temp_zp_byte0 ; store result COUNTER_OAM_ADDRESS * 4 into temp_zp_byte0

draw_loop:
	; top left of the right sprite
	; set sprite Y
	lda #COUNTER_Y
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam, X
	; set sprite X
	lda #COUNTER_X
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 3, X

	; store the sprite's tile index
	clc ; clear carry
	lda counter ; load the counter value
	and #%00001111 ; get only the 1st hex digit
	adc #NUMBERS_START ; add the NUMBERS_START to the tile index
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 1, X
	
	lda #COUNTER_PALETTE ; load the counter's palett into A
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 2, X

	;; -- 2nd hex digit --
	lda temp_zp_byte0 ; load OAM address from temp_zp_byte0 into A
	adc #4 ; add 4 to the current OAM address to get the address of the 2nd hex digit
	sta temp_zp_byte0 ; store 2nd digit OAM address into temp_zp_byte0

	; set sprite Y
	lda #COUNTER_Y
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam, X
	
	clc ; clear carry
	lda #COUNTER_X
	sbc #8
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 3, X
	
	; store the sprite's tile index
	clc ; clear carry
	lda counter ; load the counter value
	; logical shift right 4 times to divide by 16 and get 2nd hex digit
	lsr ; logical shift right
	lsr ; logical shift right
	lsr ; logical shift right
	lsr ; logical shift right
	clc ; clear carry
	adc #NUMBERS_START ; add the NUMBERS_START to the tile index
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 1, X
	
	clc ; clear carry
	lda #COUNTER_PALETTE ; load the counter's palett into A
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 2, X
:
	rts
.endproc