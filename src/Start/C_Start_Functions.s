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

    ; Applying weight to A bit of (ATTXXXXX)
    ; same logic can be applied to apply weigth to TT (type platform)
    ; push our current platform byte to stack first
    ; we will xor first random_byte_lb with _hb to get a new number
    ; then subtract the constant percentage from it (multiplied already by 2.55 (because range is not [0,100], but [0,255]) (stored in macros = WEIGHT_PLATFORM_ACTIVE_BIT))
    ; if result:
    ;   negative: pop current byte platform off stack and set not active
    ;   else: pop current byte platform off stack and set active
    pha ; keep current rand byte platform save on stack
    lda random_number_lb
    ; no clear carry here, because we want new random number -> saves instruction and more randomness
    adc random_number_hb
    sec ; set carry before subtraction
    sbc #WEIGHT_PLATFORM_ACTIVE_BIT ; applying weight here (if negative then not active, else active)
    bpl set_current_platform_active ; two '+', because i check another condition in the set to not active
    ; currently in case: active bit has to be set to inactive
    pla ; get original rand byte platform back
    and #%01111111 ; set only A bit to inactive

    ; Here we check if y distance between current and prev platform is smaller then threshold amount
    ; to keep the game playable and not have platforms to removed from one another:
    ; How:
    ;   current y pos is held by X
    ;   push a to stack and txa
    ;   subtract threshold from A
    ;   if result:
    ;       pos: (platforms too far apart)
    ;           current platform is set to active
    ;           prev y pos in zp is replaced with current y pos (inside X)
    ;       neg: (platforms close in range)
    ;           just continue
    pha
    txa ; get current platform y pos into a
    sec ; set carry before subtraction
    sbc last_y_pos_prev_platform
    sec ; overflow here is good, we need negative numbers too (in case prev y pos is from nt1 when currently in nt2), we don't need to subtract an extra 1 here
    sbc #PLATFORM_Y_DISTANCE_THRESHOLD ; now we have distance between 2 platforms and we subtract the threshold from it
    bmi :+ ; if threshold not exceeded then keep negative
    ; do not get original A random byte for platform back from stack here, this is done in set_current_platform_active!
    jmp set_current_platform_active ; else jump to set platform active code
:
    pla
    jmp skip_clamping ; we skip clamping the value to a valid range because it is inactive anyway

set_current_platform_active:
    stx last_y_pos_prev_platform ; update prev platform y pos
    pla ; get original rand byte platform back
    ora #%10000000 ; set only A bit to active


    ; check to see if rand numbers in A it's XXXXX bytes are clamped between [00000, 11101] (inclusive)
    ; this part is skipped if platform inactive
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

skip_clamping: ; when platform inactive clamping is wasted instructions

    ;choosing in which nametable array to store platform byte
    cpy #0 ; checking argument here -> if y == 0 -> use nt1, otherwise nt2
    bne :+
	sta platform_array_nametable_1, x; setting the (ATTXXXXX) to all the platforms in the array, by incrementing x
    jmp :++
:
    sta platform_array_nametable_2, x; setting the (ATTXXXXX) to all the platforms in the array, by incrementing x
:
	
    inx
    pla ; get back wether we use hb or lb
    eor #255 ; invert bits ( 0 -> -1 ; -1 -> 0) (-1 = 255)
    
	cpx #AMOUNT_PLATFORMS_PER_NAMETABLE; seeing if x has not hit 30 yet -> yes -> set N = 1
	bne iterate_platforms_loop

    rts

.endproc