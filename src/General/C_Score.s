.proc update_score
	;; constants
	SCORE_X = 48 ; counter x position
	SCORE_Y = 8 ; counter y position
	SCORE_OAM_ADDRESS = $10 ; counter sprites oam adresses
	NUMBERS_START = $20 ; numbers tile indecies start
	SCORE_PALETTE = 1 ; palette used for the counter
	SCORE_DIGITS_COUNT = 5

	clc ; clear carry to not mess up calculations

	; load SCORE_OAM_ADDRESS into A and add it 3 more time to achieve SCORE_OAM_ADDRESS * 4
	; SCORE_OAM_ADDRESS * 4 is the OAM address of the first hex digit
	lda #SCORE_OAM_ADDRESS ; load SCORE_OAM_ADDRESS into A 
	clc ; clear carry
	adc #SCORE_OAM_ADDRESS ; add SCORE_OAM_ADDRESS to A (current value = SCORE_OAM_ADDRESS * 2)
	clc ; clear carry
	adc #SCORE_OAM_ADDRESS ; add SCORE_OAM_ADDRESS to A (current value = SCORE_OAM_ADDRESS * 3)
	clc ; clear carry
	adc #SCORE_OAM_ADDRESS ; add SCORE_OAM_ADDRESS to A (current value = SCORE_OAM_ADDRESS * 4)
	sta temp_zp_byte0 ; store result SCORE_OAM_ADDRESS * 4 into temp_zp_byte0


	lda #0 ; load 0 into A
	sta temp_zp_byte1 ; store 0 to temp_zp_byte1, which is used as the digit index

	lda score
	
	sta score_copy
	lda score + 1
	sta score_copy + 1
divide_by_ten:

	lda #0 ; load 0 into A
	sta score_mod10     ; store 0 to low byte
	sta score_mod10 + 1 ; store 0 to high byte
	clc ; clear carry

	ldx #16 ; load bits count in score into X
digit_loop:
	; rotate score and mod 10
	rol score_copy
	rol score_copy + 1
	rol score_mod10
	rol score_mod10 + 1

	sec ; set carry
	lda score_mod10
	sbc #10
	tay
	lda score_mod10 + 1
	sbc #0
	bcc handle_result

	sty score_mod10
	sta score_mod10 + 1
handle_result:
	dex
	bne digit_loop

	rol score_copy
	rol score_copy + 1

draw_digit:
	; set sprite Y
	lda #SCORE_Y
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam, X
	; set sprite X
	lda #SCORE_X
	clc
	inc temp_zp_byte1
	ldx temp_zp_byte1 ; load digit index into X
	dec temp_zp_byte1
	:
		sbc #8 ; add 8 (sprite size in pixels) for each digit index
		dex
		bne :-
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 3, X

	; store the sprite's tile index
	clc ; clear carry
	lda score_mod10 ; load current digit from mod 1o
	adc #NUMBERS_START ; add the NUMBERS_START to the tile index
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 1, X
	
	lda #SCORE_PALETTE ; load the counter's palette into A
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 2, X

	lda temp_zp_byte0 ; load OAM address from temp_zp_byte0 into A
	adc #4 ; add 4 to the current OAM address to get the address of the 2nd hex digit
	sta temp_zp_byte0 ; store 2nd digit OAM address into temp_zp_byte0

	inc temp_zp_byte1 ; increment the digit index

	lda temp_zp_byte1
	cmp #SCORE_DIGITS_COUNT
	bne divide_by_ten
:
	rts
.endproc


.proc add_score
   lda score
   clc
   adc #1
   sta score
   lda score + 1
   adc #0
   sta score + 1

   rts
.endproc