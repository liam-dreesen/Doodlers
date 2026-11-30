.proc input_buffer_setup

    lda #1
    sta JOYPAD1 ; strobe on: the controller captures the button states
    sta JOYPAD2
    
    lda input_buffers ; loads the input buffer from previous frame
    sta old_input_buffers ; stores it into old input buffer
    lda input_buffers + 1
    sta old_input_buffers + 1

    lda #$80
    sta input_buffers ; resets the buffer to %10000000
    sta input_buffers + 1

    lda #0
    sta JOYPAD1 ; strobe off: buffer can now be read sequentially
    sta JOYPAD2

read_input_player_1:
    lda JOYPAD1             ; next button arrives in bit 0
    lsr                     ; shift bit 0 to carry
    ror input_buffers       ; shift carry into buffer on the left side
    bcc read_input_player_1 ; if carry == 0 jump back to read_input

read_input_player_2:
    lda JOYPAD2             ; next button arrives in bit 0
    lsr                     ; shift bit 0 to carry
    ror input_buffers + 1   ; shift carry into buffer on the left side
    bcc read_input_player_2 ; if carry == 0 jump back to read_input

    rts

.endproc