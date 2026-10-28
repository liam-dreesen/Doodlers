;*****************************************************************
; Functions
;*****************************************************************

; put your functions here: .proc and .endproc; jump to with: jmp name_func

.proc reset_nametables

;; Important!
; for setting up the nametables this way the XXXXX of ATTXXXXX of the platforms in the array cannot be at 11111 or 11110 because
; otherwise 1 or 2 parts (respectively) of the 3 tile wide platform will be drawn on the next row 
; tldr; random setting platforms XXXXX pos clamped between [00000, 11101] (inclusive)

;; What needs to be here:
; loop checking every platform in platform_array_nametable
; if active bit set -> draw it by doing:
; address ($2000 + 32 * platform_index) -> address of the active row
; get first five bytes of the platform in (platform_array_nametable + platform_index) (this is the current plaform for the row)
; so you get ATTXXXXX -> 000XXXXX in a register -> do this with and #%00011111
; idea 1: if we use 30 tiles per nametable then (240/30 = 8) meaning if we add 000XXXXX to active_row_address
; we can directly write to the right position in the nametable

    ldy #0; y = platform_array_nametable1_index
loop_platform_array_nt1:
    sty temp_zp_byte
    bit platform_array_nametable1, Y ; set the Active bit (last bit of a platform in array) to the 
    bpl platform_inactive; in case first bit (ATTXXXXX) of platform == 0 -> platform not active -> skip and continue to other platforms
    
    ;; Start Drawing platform
    ; Get the platforms active row ($2000 + 32 * platform_index)
    ; MADE AN ERROR HERE ADDRESS IS 16 BYTES AND CANNOT BE STORED INTO A, NEED ANOTHER WAY OF PUTTING THAT IN
    lda #PPU_NAMETABLE_ONE_START - 32 ; -32 is for the first time it enters increment loop (adc #32 will happen at least once)
    ldx #0
    increment_current_nt_addr: ; ($2000 + 32 * platform_index)
    adc #32
    inx
    cpx temp_zp_byte; comparing x to y
    bne increment_current_nt_addr

    pha ; Getting the position out of the platform data in the array, at the index held by Y
    lda platform_array_nametable1, Y
    and #%00011111 ; getting only 000XXXXX out of ATTXXXXX
    sta temp_zp_byte
    pla
    adc temp_zp_byte ; Adding the XXXXX position of the platform to the row position
    ; Now we have the actual address of the nametable we need to draw the platform

    ldx #0 ; X will be the tile index (0, 1, 2) ; given platform is 3 tiles long. platform pivot position is the left tile
    draw_tile: ; here the tile will be put into the nametable at the VRAM address stored currently into A AND NOW I REALISED THERE IS A MISTAKE IN MY ALGORITHM
    ;TODO
    inx
    cpx #3
    bne draw_tile

    iny
    cpy #AMOUNT_PLATFORMS_PER_NAMETABLE

    platform_inactive:

    rts
.endproc