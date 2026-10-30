;*****************************************************************
; Functions
;*****************************************************************

.proc intialize_random_number
;In a perfect scenario, we would use a seed based on a ram location or time until player starts game as the seed.
;For now we will use a predefined seed -> easy to extend upon if we already have a function for it
;ALSO dont forget this can never ever be 0 so do a check when doing a random seed!!!

lda #$25
sta random_number_hb

lda #$8F
sta random_number_lb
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