;*****************************************************************
; NMI
;*****************************************************************

.segment "CODE"
.proc nmi_code


	; save registers
	pha
	txa
	pha
	tya
	pha
    php

	lda nmi_ready
	bne continue_ppu ; nmi_ready == 0 not ready to update PPU
		jmp ppu_update_end


continue_ppu:
	cmp #2 ; nmi_ready == 2 turns rendering off -> for the heavy ppu writes
	bne cont_render
		lda #%00000000
		sta PPU_MASK ; turns off rendering for ppu
		;jsr reset_nametables ; jump but still need to return here -> FUNC NOT YET READY
		ldx #0
		stx nmi_ready
		jmp ppu_update_end  ;Update heavy stuff change this if needed.


cont_render:
	;TRANSFER sprite OAM data using DMA
	ldx #0
	stx OAM_ADDRESS
	lda #>oam
	sta OAM_DMA


	; transfer current palette to PPU
	lda ppu_control_copy
	sta PPU_CONTROL 
	lda PPU_STATUS
	lda #$3F ; set PPU address to $3F00
	sta PPU_ADDRESS
    ldx #0
	stx PPU_ADDRESS


    ;Pallete
	ldx #0 ; transfer the 32 bytes to VRAM

loop:
	lda palette, x
	sta PPU_DATA
	inx
	cpx #32
	bcc loop

	;ENABLE rendering
	lda #%00011110
	sta PPU_MASK

	; flag PPU update complete
	ldx #0
	stx nmi_ready

scroll:
    lda ppu_control_copy
    sta PPU_CONTROL

	;Update nmi stuff here


    ;Restore the scroll corectly
    lda PPU_STATUS ;Restores the toggle write
    lda scroll_x
    sta PPU_SCROLL
    lda scroll_y
    sta PPU_SCROLL    

ppu_update_end:
	; restore registers and return
    plp
	pla
	tay
	pla
	tax
	pla
	rti


.endproc