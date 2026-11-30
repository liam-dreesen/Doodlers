.proc update_score
	lda #0
	sta temp_zp_byte0

	lda score ;Load the score
	sta score_digits_base_10 ;Store it to get digits of base 10
	lda score + 1 ;Load the score
	sta score_digits_base_10 + 1 ;Store it to get digits of base 10
	jsr get_score_digits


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



	lda #0
	sta temp_zp_byte1
draw_digit:
	pla 
	cmp #$FF
	beq end

	sta temp_zp_byte2

	; set sprite Y
	lda #SCORE_Y
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam, X

	; set sprite X
	lda #SCORE_X
	clc ; clear carry
	ldx temp_zp_byte1 ; load digit index into X
	inx ; increment X, to change the digit index into 
	:
		adc #8 ; add 8 (sprite size in pixels) for each digit index
		dex ; decrement digit index in X
		bne :-; if X is not 0, branch back to previous : to repeat the loop
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 3, X

	; store the sprite's tile index
	clc ; clear carry
	lda temp_zp_byte2
	; lda score_mod10 ; load current digit from mod 10
	adc #SPRITES_NUMBERS_START ; add the NUMBERS_START to the tile index
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 1, X
	
	lda #SCORE_PALETTE ; load the counter's palette into A
	ldx temp_zp_byte0 ; load current digit's OAM address to X
	sta oam + 2, X

	lda temp_zp_byte0 ; load OAM address from temp_zp_byte0 into A
	adc #4 ; add 4 to the current OAM address to get the address of the next digit
	sta temp_zp_byte0 ; store next digit OAM address into temp_zp_byte0

	inc temp_zp_byte1 ; increment the digit index

	; lda temp_zp_byte1
	; cmp #SCORE_DIGITS_COUNT
	
	jmp draw_digit

end:
	rts
.endproc

; gets the value from temp_zp_byte2, there is the difference in scroll_y stored
.proc add_score
   lda score
   clc
   adc temp_zp_byte2
   sta score
   lda score + 1
   adc #0
   sta score + 1

   rts
.endproc


;; pushes score digits to the stack
;; store the digit offset in temp_zp_byte0 before calling!
.proc get_score_digits
	pla
	sta return_address
	pla
	sta return_address + 1

	lda #$FF ; push terminating character to the stack
	pha

;; -- Init score digit calculations --
	lda #0 ; load 0 into A
	sta temp_zp_byte1 ; store 0 to temps_zp_byte1, which is used as the digit index

	lda score_digits_base_10      ; load low byte of score into A
	sta score_copy ; store it into low byte of score_copy
	lda score_digits_base_10 + 1      ; load high byte of score into A
	sta score_copy + 1 ; store it into high byte of score_copy

divide_by_ten:
	lda #0 ; load 0 into A
	sta score_mod10 ; store 0 to low byte
	clc ; clear carry

	ldx #16 ; load bits count in score into X
digit_divloop: ; loop to get mod 10 of one digit
	; rotate left the score, the left most bit will be in the carry
	rol score_copy
	rol score_copy + 1
	; rotate left score_mod10, the carry will be inserted as the right-most bit
	rol score_mod10

	sec ; set carry
	lda score_mod10 ; load score_mod10
	sbc #10 ; subtract 10 from score_mod10 in A
	bcc handle_result ; if carry is clear then score_mod10 < 10, so branch to handle_result

	; else carry is set, so score_mod10 < 10
	sta score_mod10 ; so store score_mod10 - 10 from A into score_mod10
handle_result:
	dex ; decrement X (current bit of the number)
	bne digit_divloop ; if X is not 0, branch to digit_divloop

	; final rotate left for the score_copy to get it to its original value
	rol score_copy
	rol score_copy + 1

	lda score_mod10
	clc
	adc temp_zp_byte0
	pha

	inc temp_zp_byte1 ; increment the digit index

	lda temp_zp_byte1
	cmp #SCORE_DIGITS_COUNT
	bne divide_by_ten

	lda return_address + 1
	pha
	lda return_address
	pha
	rts
.endproc