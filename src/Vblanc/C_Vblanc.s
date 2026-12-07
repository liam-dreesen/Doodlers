;*****************************************************************
; NMI
;*****************************************************************

.segment "CODE"

	; save registers
	pha
	txa
	pha
	tya
	pha
	lda temp_zp_byte0
	pha
	lda temp_zp_byte1
	pha
	lda temp_zp_byte2
	pha
    php

	lda nmi_ready
	bne continue_ppu ; nmi_ready == 0 not ready to update PPU
	jmp ppu_update_end
	

continue_ppu:
	cmp #2 ; nmi_ready == 2 turns rendering off -> for the heavy ppu writes
	bne continue_render
		
		jsr heavy_rendering

continue_render:
	;TRANSFER sprite OAM data using DMA
	ldx #0
	stx OAM_ADDRESS
	lda #>oam
	sta OAM_DMA

	jsr redraw_nametable_row_buffer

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

	jsr scroll_behaviour

ppu_update_end:
	; restore registers and return
    plp
	pla
	sta temp_zp_byte2
	pla
	sta temp_zp_byte1
	pla
	sta temp_zp_byte0
	pla
	tay
	pla
	tax
	pla
	rti