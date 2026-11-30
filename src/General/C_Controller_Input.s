.proc input_buffer_setup

    lda #1
    sta JOYPAD1 ; strobe on: teh controller captures the button states
    lda #$80
    sta input_buffer ; resets the buffer to %10000000

    lda #0
    sta JOYPAD1 ; strobe off: buffer can now be read sequentially

read_input:
    lda $4016           ; next button arrives in bit 0
    lsr a               ; shift bit 0 to carry
    ror input_buffer    ; shift carry into buffer on the left side
    bcc read_input      ; if carry == 0 jump back to read_input

    rts

.endproc