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
	bne cont_render
		lda #%00000000
		sta PPU_MASK ; turns off rendering for ppu

		lda ppu_control_copy
		and #%01111111    ;first bit sets nmi interrupts on or off, need to be off for heavy rendering
		sta PPU_CONTROL
		;sta ppu_control_copy

		;jsr set_background_color ; writes to ppu address $3F00 the background color to be used in the game
		
		lda end_screen_info ; load end_screen_info into A
		lsr ; get A into carry
		lsr ; get D into carry
		bcc :+ ; if D is 0, skip to next :
			; else draw the end screen
			jsr draw_end_screen
			jmp :+++
		:
		
		;Based on whether the start screen is used or the gameplay loop
		lda is_at_start_screen
		beq :+
			;START SCREEN 
			;Based on whether the start screen is already drawn or not. 
			lda needs_to_draw_start_screen 
			beq :++
				jsr setup_palette
				jsr draw_start_screen
				jmp :++

		: ;GANEPLAY LOOP, put code here
		lda #0 ; A is argument for draw_platform_nametables (0 ? nt1 : nt2)
		jsr draw_platform_nametables
		lda #1 ; A is argument for draw_platform_nametables (0 ? nt1 : nt2)
		jsr draw_platform_nametables
	
		: ;Enable everything again
		ldx #0 ;Tells the vblanc, to tell we do not currently need to update the graphics
		stx nmi_ready

		;ENABLE rendering
		lda #%00011110
		sta PPU_MASK

		lda ppu_control_copy
		ora #%10000000
		sta PPU_CONTROL
		sta ppu_control_copy
		jmp ppu_update_end


cont_render:
	;TRANSFER sprite OAM data using DMA
	ldx #0
	stx OAM_ADDRESS
	lda #>oam
	sta OAM_DMA


	; transfer current palette to PPU
	;lda ppu_control_copy
	;sta PPU_CONTROL 
	;lda PPU_STATUS
	;lda #$3F ; set PPU address to $3F00
	;sta PPU_ADDRESS
    ;ldx #0
	;stx PPU_ADDRESS
;
;
    ;;Pallete
	;ldx #0 ; transfer the 32 bytes to VRAM

;loop:
	;lda palette, x
	;sta PPU_DATA
	;inx
	;cpx #32
	;bcc loop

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