;*****************************************************************
; Functions
;*****************************************************************
.proc initialize_sram
;Check whether SAVE is drawn in memory, if it is. It means SRAM is initialized: otherwise possibility for "garbage" (not really but still good practice)

lda #'s' ;loads a letter into a
cmp init_text ;check whether this letter is already in sram
beq end ;If it is -> sram is initialized. If not continue for the rest of the letters
    sta init_text ;Store the letter in sram so we know it is initialized

lda #'a' ;loads a letter into a
cmp init_text + 1 ;check whether this letter is already in sram
beq end ;If it is -> sram is initialized. If not continue for the rest of the letters
    sta init_text + 1 ;Store the letter in sram so we know it is initialized

lda #'v' ;loads a letter into a
cmp init_text + 2 ;check whether this letter is already in sram
beq end ;If it is -> sram is initialized. If not continue for the rest of the letters
    sta init_text + 2 ;Store the letter in sram so we know it is initialized

lda #'e' ;loads a letter into a
cmp init_text + 3 ;check whether this letter is already in sram
beq end ;If it is -> sram is initialized. If not continue for the rest of the letters
    sta init_text + 3 ;Store the letter in sram so we know it is initialized

initialize_save_data:
lda #0 ;Put the highscore to 0, this only happens on startup of game
sta highscore
sta highscore + 1

end:
rts
.endproc

.proc save_highscore
;Save the new highscore if the new score is bigger

lda game_info ;Load the game info
and #%00000100 ;Check whether 2 player is on or off
cmp #%00000100
beq end ;If on, do not save the highscore

lda score + 1 ;Loads the score high byte
cmp highscore + 1 ;Compare to the highscore high byte
bcc end ;If(score < highscore) end
    sta highscore + 1 ;If (score >= highscore) store the new highscore hb
    beq check_score_lb ;If the hb of score is == to highscore. check which lb score is bigger
        lda score ;this happens when highscore hb > score hb, so lb also needs to change
        sta highscore

    check_score_lb:
    lda score ;Loads the score low byte
    cmp highscore ;Compare to the highscore low byte
    bcc end ;If(score < highscore) end
        lda score ;Store the score lb if (score >= highscore)
        sta highscore
        jmp end
end:
rts
.endproc

.proc draw_highscore
;Draw the highscore -> highscore: 00000
lda #TILE_NUMBERS_START ;The start position of the tile in vram of the number 0
sta temp_zp_byte0

lda highscore ;Load the score
sta score_digits_base_10 ;Store it to get digits of base 10
lda highscore + 1 ;Load the score
sta score_digits_base_10 + 1 ;Store it to get digits of base 10
jsr get_score_digits

ldx #HIGHSCORE_AMOUNT_LETTERS ;Store in x the amount of letters, we push in reverse order letters on stack

loop:
    dex ;Decrement loop idx
    lda highscore_text, x ;Load into a the first letter in reverse order
    pha ;Push A
    cpx #0 ;Check if we went through all the letters, if not continue
    bne loop

lda #HIGHSCORE_LB_POSITION ;Load the high byte of the position
pha ;Push on stack
lda #HIGHSCORE_HB_POSITION ;Load the low byte of the position
pha ;Push on stack
jsr draw_tile_text ;Draw all the text that is pushed on stack

rts
.endproc

