;*****************************************************************
; Functions
;*****************************************************************

.proc intialize_random_number
;This just check whether the hb is 0, and change it if its the case -> if 0 it would break the random.
;Lb can be 0, this is not so important at all! it will become non zero over some time

lda random_number_hb ;loads the random hb
cmp #0 ;compares if it is 0
bne end ;If it is not 0 continue
    lda #$8C ;If it is 0 put some other value in it, doesnt matter
    sta random_number_hb ;store in A

end:

ldy #0 ; looping to make random number more random at start
create_random_number_loop:
    iny
    jsr create_random_number
cpy #20
bcc create_random_number_loop

rts

.endproc

.proc update_random_seed_start_screen
;This is the update which will set a random seed for the randomization
;This is based on how long you wait until pressing button
;I also do not reset this, so yes when playing games multiple times there will still be garbage in there, which is no problem at all

clc ;Clears the carry
lda random_number_hb ;Load random hb
adc #1 ;Add and not increment because apperently increment doesnt set carry flag
bcc :+
    sta random_number_hb
    lda random_number_lb
    clc
    adc #1
    sta random_number_lb
    jmp :++
:
sta random_number_hb ; store random hb
:

;Honesly this is just so we have a different number then the hb which is semi random
lda random_number_lb ;load random lb
lsr ;shift right
lsr ;shift right
eor #%01011000 ;Does some xor stuff to get a different number

rts
.endproc

.proc create_random_number
;Puts a random 16 bit number in : (random_number_hb, random_number_lb)
;IMPORTANT NEVER IN YOUR LIFE CHANGE THIS AS ITS USED TO GENERATE THE NEXT RANDOM NUMBER. ONLY EVER READ FROM IT!!!!!
;This code is based on galois lfsr, look wikipedia and nesdevhacker video for more info
;https://en.wikipedia.org/wiki/Linear-feedback_shift_register
;https://www.youtube.com/watch?v=HSUvPVTVRCw

;Shift all bits to the right: 00100101 01010101 -> 00010010 10101010
lda random_number_hb
lsr
sta random_number_hb

lda random_number_lb
ror
sta random_number_lb
;End shift

;Does some eor stuff if the carry flag is 1
bcc end
    lda random_number_hb
    eor #%10110100
    sta random_number_hb
;End eor

end:
rts

.endproc