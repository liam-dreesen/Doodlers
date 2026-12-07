;*****************************************************************
; Functions
;*****************************************************************

;;; Summary:
;; needs to be called once at reset
;; will initialize some RAM with start value
;; in current code all zp and BSS RAM start with #00 loaded
;; modifies: 
;;    reg A value
;;; end:

.proc intialize_specific_RAM_start_values
   lda #29
   sta last_y_grid_value_on_refresh
   lda #255
   sta last_y_pos_prev_platform
   lda #(MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS + 1)
   sta lowest_y_pos_moving_platforms
   rts
.endproc

;;; Summary:
;; Sets up current palette in use in BSS ram to write to ppu later
;; Could be expanded with params if we use more palettes then we currently do
;;;
.proc put_palette_in_bss
   ldx #0
paletteloop:
	lda default_palette, x
	sta palette, x
	inx
	cpx #32
	bcc paletteloop

   rts
.endproc

;;; Summary:
; will randomize platform array of a nametable given through argument
; --> Param: (y == 0 ? nt1 : nt2)
; --> Will overwrite temp_zp_byte0 ; in case that code called in another function that also uses it, edit the code so it restores temp_zp_byte0 (use stack for this)
;;;
.proc randomize_platform_arrays
;This code is meant to be callable for both nametables and randomizes their x positions and activity, use the randomness for this!
;at the end of the code you need to tell the nmi also to update the renderer; nope that is seperate

	; setting platforms XXXXX pos clamped between [00000, 11101] (inclusive) (from left to right)
    lda #0 ; A will determine to use lb or hb of rand function (so randomization happens #AMOUNT_PLATFORMS_PER_NT/2 times)
    sta temp_zp_byte1 ; param deciding direction of filling -> 0 : top down ; !0 -> bottom up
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
    
    jsr load_random_platform_in_array ; overwrite platform in platform array with new one
	
    inx
    pla ; get back wether we use hb or lb
    eor #255 ; invert bits ( 0 -> -1 ; -1 -> 0) (-1 = 255)
    
	cpx #AMOUNT_PLATFORMS_PER_NAMETABLE; seeing if x has not hit 30 yet -> yes -> set N = 1
	bne iterate_platforms_loop
      rts
.endproc

;;;; Summary:
;; Probably the most important function in all of platform generation
;; will overwrite platform at provided index in one of the platform arrays
;; based on: distance between platforms threshold (in macros)
;;           Active to Not Active percentage
;; function will be reused
;;    in setting up the nametables at start gameplay
;;    and at runtime refresh
;; Param:
;;    reg A: random byte (from random generator)
;;    reg Y: nt selection: == 0 -> nt1 ; else: nt2
;;    reg X: current Row ( = index in array = row in nametable )
;;    temp_zp_byte1: deciding direction of filling -> 0 : top down ; !0 -> bottom up
;; Returns:
;;    Nothing
;; Modifies:
;;    temp_zp_byte0
;;;;
.proc load_random_platform_in_array

   ;; const values
    MAX_BOUNDARY_XXXXX_INCLUSIVE = %00011101
   ;;

      ; Applying weight to A bit of (ATTXXXXX)
      ; same logic can be applied to apply weigth to TT (type platform)
      ; push our current platform byte to stack first
      ; we will xor first random_byte_lb with _hb to get a new number
      ; then subtract the constant percentage from it (multiplied already by 2.55 (because range is not [0,100], but [0,255]) (stored in macros = WEIGHT_PLATFORM_ACTIVE_BIT))
      ; if result:
      ;   negative: pop current byte platform off stack and set not active
      ;   else: pop current byte platform off stack and set active

      ;; set type to either normal or cloud TT = 1_
      ; will be overridden when the platform is inactive and selected for being transparent
      pha ; a is current rand byte platform
      lda random_number_hb ; using high byte here, because refreshing platforms at runtime decides platform type based on low byte
      sta temp_zp_byte0
      sec ; set carry before subtraction
      sbc #WEIGHT_NORMAL_PLATFORM_TO_CLOUD ; applying weight here (if overflowed to negative -> cloud type)
      sta temp_zp_byte0
      bcs :+
         ; in here we set the type to normal
         pla
         and #%10011111 ; clear TT
         ora #PLATFORM_TYPE_CLOUD ; TT normal = 11
         jmp :+++
      :

      lda game_info
      and #%00000100
      cmp #%00000100
      beq :+
         lda temp_zp_byte0
         sec ; set carry before subtraction
         sbc #WEIGHT_NORMAL_PLATFORM_TO_TRAMPOLINE ; applying weight here (if overflowed to negative -> cloud type)
         bcs :+
            ; in here we set the type to cloud
            pla
            and #%10011111 ; clear TT
            ora #PLATFORM_TYPE_TRAMPOLINE ; TT normal = 11
            jmp :++
      :
         ; in here we set the type to cloud
         pla
         and #%10011111 ; clear TT
         ora #PLATFORM_TYPE_NORMAL ; TT normal = 10
      :
      
      ;; end setting type

      pha ; keep current rand byte platform save on stack
      lda random_number_lb
      ; no clear carry here, because we want new random number -> saves instruction and more randomness
      adc random_number_hb ; doing this for determining platform active or not ( have to use both, because otherwise on hb or lb would always be (in)active )
      sec ; set carry before subtraction
      sbc #WEIGHT_PLATFORM_ACTIVE_BIT ; applying weight here (if overflowed to negative -> not active)
      bcc set_current_platform_active
      ; currently in case: active bit has to be set to inactive
      pla ; get original rand byte platform back
      and #%01111111 ; set only A bit to inactive

      ; Here we check if y distance between current and prev platform is smaller then threshold amount
      ; to keep the game playable and not have platforms to removed from one another:
      ; How:
      ;   current y pos is held by X
      ;   push a to stack 
      ;   transfer x to a with X being current y position
      ;   subtract current - previous -> if overflow occurs (meaning previous bigger then current) -> then we just switched nt
      ;   check if overflow occured:
      ;       true: distance between = #AMOUNT_PLATFORMS_PER_NAMETABLE - previous_y_pos + current_y_pos -> store in A
      ;       false: distance between = A (has already been calculated) (remember: current - previous)
      ;   subtract threshold from A (A being distance between)
      ;   if result:
      ;       pos: (platforms too far apart)
      ;           current platform is set to active
      ;           prev y pos in zp is replaced with current y pos (inside X)
      ;       neg: (platforms close in range)
      ;           just continue
      pha
      ; the following block of code will get the distance between previous and current platform
      lda temp_zp_byte1 ; temp_zp_byte1 is direction of filling: 0 -> top down, 1 -> bottom up
      beq :+
         ; in case direction of filling != 0 -> filling from bottom up
         ; do: lastY - currentY -> (lastY > currentY (unless switch nt (then overflow)))
         lda last_y_pos_prev_platform ; A = lastY = first operand for sbc below
         stx temp_zp_byte0 ; currentY into operand (for sbc below)
         jmp :++
         ; ASK
         ;sta temp_zp_byte2 ; keep current platform_y into temp zp for later -> we need to get original current platform pos back in X after this branch
      :
         ; else filling top down
         ; do: currentY - lastY -> (currentY > lastY (unless switch nt (then overflow)))
         lda last_y_pos_prev_platform ; A = prevY = first operand for sbc below
         sta temp_zp_byte0 ; lastY into operand (for sbc below)
         txa ; get current_platform_y_pos into A
      :

      ;; Getting distance between into A
      sec ; set carry before subtraction
      sbc temp_zp_byte0 ; overflow example: 2 - 29 -> overflows and clears carry
      ; if result overflowed (carry is clear (for subtraction)) then change nt occured -> then we need to do 30 - last_y_pos + current_y_pos to find distance
      bcs no_overflow_occured ; if no overflow occured, than distance_between the 2 platforms is correct so go onto check if under threshold
      
      ;; Overflow occured -> switch nt
      ;; How:
      ;;    (AMOUNT_PLATFORMS_PER_NT + 1) - (y pos of previous nt (will be large like 28,29...))
      ;;       (AMOUNT_PLATFORMS_PER_NT + 1: because when we add y pos current after getting the amount of tiles between prev nt Y and end nt we add 1 for the first tile instead of 0) 
      ;;    Then to this add (y pos of new nt (this will be small, like 1,2,...))
      ;;    Result is correct distance between in A
      ; Doing AMOUNT_PLATFORM_PER_NT - y pos of previous nt
      lda #AMOUNT_PLATFORMS_PER_NAMETABLE
      sec ; setting carry before subtraction
      sbc temp_zp_byte0 ; top to bottom -> temp_zp0 = current ; bottom to top -> temp_zp0 = last
      ; Adding the y pos of new nt
      pha
      lda temp_zp_byte1 ; temp_zp_byte1 is direction of filling: 0 -> top down, 1 -> bottom up
      beq :+
         ; in case bottom up -> operand is lastY
         lda last_y_pos_prev_platform ; we pull a off stack later so we could just use it here
         sta temp_zp_byte0 ; operand sbc is lastY
         jmp :++
      :
         ; else case top down -> operand is currentY
         stx temp_zp_byte0 ; operand sbc is currentY
      :
      pla
      clc ; clearing carry before addition
      adc temp_zp_byte0
      ; end adding

      ;; Got distance between in A

   no_overflow_occured:
      ;;; will go through this code after overflow corrections

      sec ; setting carry before addition (in case we had an overflow)
      sbc #PLATFORM_Y_DISTANCE_THRESHOLD ; now we have distance between 2 platforms and we subtract the threshold from it
      bmi :+ ; if threshold not exceeded then keep negative
      ; do not get original A random byte for platform back from stack here, this is done in set_current_platform_active!
      jmp set_current_platform_active ; else jump to set platform active code
   :
      ;; in here the platform is inactive
      ;; next step: take chance to set platform transparent
      lda random_number_hb ; taking rand byte, note: IS HIGH BYTE, refresh platforms at runtime is based on LOW BYTE
      sec ; set carry before subtraction
      sbc #WEIGHT_PLATFORM_TRANSPARENT ; applying weight here (if overflow into negative, then platform is transparent and active )
      bcs set_platform_inactive
         pla ; get random platform byte back
         and #%10011111 ; set TT to 00 -> platform type is now transparent
         pha ; put it back
         jmp set_current_platform_active
      
   set_platform_inactive:
      pla ; get random platform byte back
      jmp skip_clamping ; we skip clamping the value to a valid range because it is inactive anyway

   set_current_platform_active:
      pla ; get original rand byte platform back
      pha ; we still need it
      and #%01000000 ; get the first T out of there
      beq :+
         ; in case the platform is collideable (first T == 0), then update last_y_pos to current platforms row
         stx last_y_pos_prev_platform ; update prev platform y pos
      :
      pla ; get original byte back
      ora #%10000000 ; set A bit to active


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
   rts
.endproc

.proc load_players_sprite
   ;; constants ; ASK
   PLAYER_1_PALETTE = $00
   PLAYER_2_PALETTE = $01

   lda #PLAYER_1_PALETTE ; load player 1 palette in temp_zp_byte0 to load each sprite with
   sta temp_zp_byte0     ; "  "
   
   ldx #0 ; player counter
   ldy #(8 * 4) ; start of first sprite
loop:
; top left of the player's sprite
   ; set sprite Y
 	lda #255
 	sta oam, y
   iny
   ; set sprite tile
 	lda #0
 	sta oam, y
   iny
   ; set sprite palette
 	lda temp_zp_byte0
 	sta oam, y
   iny
   ; set sprite X
 	lda #0
 	sta oam, y
   iny

; top right of the player's sprite 
   ; set sprite Y
 	lda #255
 	sta oam, y
   iny
   ; set sprite tile
 	lda #1
 	sta oam, y
   iny
   ; set sprite palette
 	lda temp_zp_byte0
 	sta oam, y
   iny
   ; set sprite X
 	lda players_x, X
   adc #0
 	sta oam, y
   iny

; bottom left of the player's sprite
   ; set sprite Y
 	lda #255
 	sta oam, y
   iny
   ; set sprite tile
 	lda #2
 	sta oam, y
   iny
   ; set sprite palette
 	lda temp_zp_byte0
 	sta oam, y
   iny
   ; set sprite X
 	lda players_x, X
   adc #0
 	sta oam, y
   iny

; bottom right of the player's sprite
   ; set sprite Y
 	lda #255
 	sta oam, y
   iny
   ; set sprite tile
 	lda #3
 	sta oam, y
   iny
   ; set sprite palette
 	lda temp_zp_byte0
 	sta oam, y
   iny
   ; set sprite X
 	lda players_x, X
   adc #0
 	sta oam, y
   iny

   lda #PLAYER_2_PALETTE ; loads player 2 pallette in temp_zp_byte0
   sta temp_zp_byte0     ; "  "
   inx ; inceases X to have player 2 logic/loaded
   cpx #2 ; compares if player 2 was loaded
   bne loop ; branches back to loop if not the case

   rts

.endproc