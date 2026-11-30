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
		
		lda game_info ; load game_info into A
		asl ; shift left to get S into the carry
		asl ; shift left to get s into the carry
		asl ; shift left to get E into the carry
		asl ; shift left to get e into the carry
		bcc :+ ; if D is 0, skip to next :
			; else draw the end screen
			jsr draw_end_screen
			jmp end_screen_check
		:
		
		;Based on whether the start screen is used or the gameplay loop
		; lda is_at_start_screen
		lda game_info ; load game_info into A
		asl ; shift left to get S into the carry
		bcc end_screen_check
			;START SCREEN 
			;Based on whether the start screen is already drawn or not. 
			lda game_info ; load game_info into A
			asl ; shift left to get S into the carry
			asl ; shift left to get s into the carry
			; beq :++
			bcc :+
				jsr setup_palette
				jsr draw_start_screen
			:
			lda select_info ; load select_info into A
			and #%00001000 ; get the S bit meaning Switch happened
			cmp #%00001000
			bne :+ ; branch if not the case
				jsr reload_selection ; reload function
			:
			jmp enable ; skips gameplay loop

	end_screen_check:
		lda game_info ; load game_info into A
		asl ; shift left to get S into the carry
		asl ; shift left to get s into the carry
		asl ; shift left to get E into the carry
		bcc gameplay_loop
			lda select_info ; load select_info into A
			and #%00001000 ; get the S bit meaning Switch happened
			cmp #%00001000
			bne :+ ; branch if not the case
				jsr reload_selection ; reload function
			:
			jmp enable ; skips gameplay loop			

	gameplay_loop: ;GAMEPLAY LOOP, put code here
		
		jsr clear_background	
		lda #0 ; A is argument for draw_platform_nametables (0 ? nt1 : nt2)
		jsr draw_platform_nametables
		lda #1 ; A is argument for draw_platform_nametables (0 ? nt1 : nt2)
		jsr draw_platform_nametables
	
	enable: ;Enable everything again
		ldx #0 ;Tells the vblanc, to tell we do not currently need to update the graphics
		stx nmi_ready

		;ENABLE rendering
		lda #%00011110
		sta PPU_MASK

		lda ppu_control_copy
		ora #%10000000
		sta PPU_CONTROL
		sta ppu_control_copy

cont_render:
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