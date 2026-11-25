;*****************************************************************
; Moving Platform
;*****************************************************************

;;;;
;;;; TEMP MACROS
;;;;
AMOUNT_MOVING_PLATFORMS = 13
LENGTH_MOVING_PLATFORM = 3 ; length in tiles for one moving platform (will be the amount of sprite one moving platform takes up)
START_SPRITE_MOVING_PLATFORM_CHR = 48 ; the tile in the chr where the moving platform's data starts
START_SPRITE_INDEX_MOVING_PLATFORM_OAM = 24 ; reserving sprite index 20 - 22 in oam for the (first?) moving platform
PALETTE_MOVING_PLATFORM = 1 ; based on sprite palette defined in NESJump.s
OAM_ACCESS_SPRITE = 1
;;;;

;;;;;; Summary:
;; Function that will initialize the sprites of the moving platform from the chr into "oam" in working ram
;; Imediatly setting there position off screen
;;;; Params:
;;      None
;;;; Modifies:
;;      oam
;;      temp_zp_byte0
;;      A, X, Y
;;;; Needs:
;;      Space in oam
;;;;;; End Summary
.proc initialize_moving_platforms
    lda #>oam ; loading high byte of oam -> given it is 256 bytes big the high byte won't ever change, so we can keep it as is
    sta enemies_initialize_oam_adress + 1 ; storing this in the hight byte of the temporary address used for initializing in oam; + 1-> for indexing later with y (because oam is 16 bit address (temp_zp1 will act as an offset -> so $02 + $__ (give oam starts at $0200)))
    lda #<oam ; loading the low byte of oam, should be $00
    sta enemies_initialize_oam_adress

    ; we will use y to offset to the current oam address
    ldy #(START_SPRITE_INDEX_MOVING_PLATFORM_OAM * 4 + OAM_ACCESS_SPRITE) ; * 4 because each 8x8 pixel sprite takes up 4 bytes in the oam in working ram
    ldx #0 ; will keep track of the amount of complete moving platforms in the oam
    put_moving_platform_sprite_in_oam:
        cpx #AMOUNT_MOVING_PLATFORMS
        bcs moving_platorms_init_completed ; in case the platform number we just handled > amount platforms we want -> exit this function 
        inx ; says we are at next moving platform
        lda #START_SPRITE_MOVING_PLATFORM_CHR
        sta temp_zp_byte0 ; temp_zp0 is going to hold which sprite in the chr we want to put into the oam in the loop underneath 
        put_chr_tile_in_oam:
            ;; putting in chr tile and palette
            lda temp_zp_byte0 ; getting sprite chr index we need
            sta (enemies_initialize_oam_adress), Y ; the -1 will cause it to 
            iny ; y will now point to the palette of the sprite in oam
            lda #PALETTE_MOVING_PLATFORM
            sta (enemies_initialize_oam_adress), Y

            ;; increasing y for iterating
            iny ; increasing y by 3, because the next sprite data in oam starts there
            iny ; doing iny three times is both easier to read and takes less instructions then transferring to A and adding 3 to it
            iny

            ;; checking the end of the loop reached
            lda temp_zp_byte0
            cmp #(START_SPRITE_MOVING_PLATFORM_CHR + LENGTH_MOVING_PLATFORM - 1) ; check if we added all of the tiles in chr into oam
            bcs put_moving_platform_sprite_in_oam ; in case current chr tile >= max chr tile for moving platform, then move to second
            ; in case not on last chr tile
            inc temp_zp_byte0 ; go to next tile in chr
            jmp put_chr_tile_in_oam ; continue for next tile in chr
    moving_platorms_init_completed:
        rts
.endproc