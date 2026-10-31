;*****************************************************************
; Functions
;*****************************************************************


;;; Summary:
; will randomize platform array of a nametable given through argument
; --> Param: (y == 0 ? nt1 : nt2)
;;;
.proc randomize_platform_arrays
;This code is meant to be callable for both nametables and randomizes their x positions and activity, use the randomness for this!
;at the end of the code you need to tell the nmi also to update the renderer; nope that is seperate

    ;; const values
    MAX_BOUNDARY_XXXXX_INCLUSIVE = %00011101
    ;;

	; setting platforms XXXXX pos clamped between [00000, 11101] (inclusive) (from left to right)
    lda #0 ; A will determine to use lb or hb of rand function (so randomization happens #AMOUNT_PLATFORMS_PER_NT/2 times)
    ldx #0 ; X is incremented
iterate_platforms_loop:
    pha ; push wether we currently use hb or lb to stack
    cmp #0
    bne :+
    jsr create_random_number ; creating random number stored in zp (random_number_hb, and _lb)
    lda random_number_lb
    jmp :++
    :
    lda random_number_hb
    :

    ; check to see if rand numbers in A it's XXXXX bytes are clamped between [00000, 11101] (inclusive)
    ; How: 
    ;   first push rand number to stack
    ;   then and with 00011111 ; isolating the XXXXX
    ;   sbc the max boundary (if result 0 N flag is also set) -> if
    ;       negative: branch on and pop stack
    ;       positive: pop stack and substract #2 from it (why subtract two and not just set to 11101? -> to give it more random)
    pha
    and #%00011111 ; isolating XXXXX
    sec ; set carry before subtraction
    sbc #MAX_BOUNDARY_XXXXX_INCLUSIVE ; if result == 0 -> N flag also set
    bmi :+
    pla ; get original random byte back
    sec ; set carry before subtraction
    sbc #%00000010 ; subtracting #2 here, basically clamping the value
    jmp :++ ; jumping further to not pop stack again
    :
    pla ; in case already withing range -> just get full random byte back
    :

    cpy #0 ; checking argument here -> if y == 0 -> use nt1, otherwise nt2
    bne :+
	sta platform_array_nametable_1, x; setting the (ATTXXXXX) to all the platforms in the array, by incrementing x
    :
    cpy #0
    beq :+
    sta platform_array_nametable_2, x; setting the (ATTXXXXX) to all the platforms in the array, by incrementing x
    :
	
    inx
    pla ; get back wether we use hb or lb
    eor #255 ; invert bits ( 0 -> -1 ; -1 -> 0) (-1 = 255)
    
	cpx #AMOUNT_PLATFORMS_PER_NAMETABLE; seeing if x has not hit 30 yet -> yes -> set N = 1
	bne iterate_platforms_loop
      rts
.endproc

.proc load_player_sprite
    ;; constants
    PLAYER_PALETTE = $00

    clc ; clear carry to not mess up calculations

    ; top left of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #0
 	sta oam + (0 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #0
 	sta oam + (0 * 4) + 3
    ; set sprite tile
 	lda #0
 	sta oam + (0 * 4) + 1
    ; set sprite palette
 	lda #PLAYER_PALETTE
 	sta oam + (0 * 4) + 2

    ; top right of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #0
 	sta oam + (1 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #8
 	sta oam + (1 * 4) + 3
    ; set sprite tile
 	lda #1
 	sta oam + (1 * 4) + 1
    ; set sprite palette
 	lda #PLAYER_PALETTE
 	sta oam + (1 * 4) + 2

    ; bottom left of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #8
 	sta oam + (2 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #0
 	sta oam + (2 * 4) + 3
    ; set sprite tile
 	lda #2
 	sta oam + (2 * 4) + 1
    ; set sprite palette
 	lda #PLAYER_PALETTE
 	sta oam + (2 * 4) + 2

    ; bottom right of the player's sprite
    ; set sprite Y
 	lda player_y
    adc #8
 	sta oam + (3 * 4) + 0
    ; set sprite X
 	lda player_x
    adc #8
 	sta oam + (3 * 4) + 3
    ; set sprite tile
 	lda #3
 	sta oam + (3 * 4) + 1
    ; set sprite palette
 	lda #PLAYER_PALETTE
 	sta oam + (3 * 4) + 2

    rts
.endproc