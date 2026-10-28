;*****************************************************************
; Header
;*****************************************************************

.segment "HEADER"
INES_MAPPER = 0 ; 0 = NROM
INES_MIRROR = 0 ; 0 = horizontal mirroring, 1 = vertical mirroring
INES_SRAM   = 0 ; 1 = battery backed SRAM at $6000-7FFF

.byte 'N', 'E', 'S', $1A ; ID 
.byte $02 ; 16k PRG bank count
.byte $01 ; 8k CHR bank count
.byte INES_MIRROR | (INES_SRAM << 1) | ((INES_MAPPER & $f) << 4)
.byte (INES_MAPPER & %11110000)
.byte $0, $0, $0, $0, $0, $0, $0, $0 ; padding

;*****************************************************************
; VECTORS
;*****************************************************************

.segment "VECTORS"
.word nmi
.word reset
.word irq

;*****************************************************************
; Tiles
;*****************************************************************

.segment "TILES"
.incbin "NESJump.chr"

;*****************************************************************
; OAM
;*****************************************************************

.segment "OAM"
oam: .res 256	; sprite OAM data

;*****************************************************************
; ZeroPage
;*****************************************************************

.segment "ZEROPAGE"

nmi_ready: .res 1 ;NMI

scroll_x: .res 1
scroll_y: .res 1
ppu_control_copy: .res 1

;*****************************************************************
; RAM
;*****************************************************************

.segment "BSS"
palette: .res 32 ;Current palette

;*****************************************************************
; MACRO'S
;*****************************************************************

;PPU
PPU_CONTROL = $2000 ; PPU Control Register 1 (Write)
PPU_MASK = $2001 ; PPU Control Register 2 (Write)
PPU_STATUS = $2002; PPU Status Register (Read)
OAM_ADDRESS = $2003 ; PPU SPR-RAM Address Register (Write)
OAM_DATA = $2004 ; PPU SPR-RAM I/O Register (Write)
PPU_SCROLL = $2005 ; PPU VRAM Address Register 1 (Write)
PPU_ADDRESS = $2006 ; PPU VRAM Address Register 2 (Write)
PPU_DATA = $2007 ; VRAM I/O Register (Read/Write)
OAM_DMA = $4014 ; Sprite DMA Register

;APU
APU_DM_CONTROL = $4010 ; APU Delta Modulation Control Register (Write)
APU_CLOCK = $4015 ; APU Sound/Vertical Clock Signal Register (Read/Write)

;JOYPADS
JOYPAD1 = $4016 ; Joypad 1 (Read/Write)
JOYPAD2 = $4017 ; Joypad 2 (Read/Write)

;GAMEPADS
PAD_A      = $01
PAD_B      = $02
PAD_SELECT = $04
PAD_START  = $08
PAD_UP      = $10
PAD_DOWN      = $20
PAD_LEFT      = $40
PAD_RIGHT      = $80

;*****************************************************************
; Interrupt
;*****************************************************************

.segment "CODE"
irq:
	rti

;*****************************************************************
; SETUP
;*****************************************************************

.segment "CODE"
.proc reset

    ;PUTS everything on 0 so we can do a clean setup
	sei			;mask interrupts
	lda #0
	sta PPU_CONTROL	;disable NMI
	sta PPU_MASK	;disable rendering
	sta APU_DM_CONTROL	;disable DMC IRQ
	lda #$40
	sta JOYPAD2		;disable APU frame IRQ

    ;DISABLE decimal mode
	cld

    ;RESET the stack
	ldx #$FF
	txs
    
	;WAIT for first vBlank
	bit PPU_STATUS

wait_vblank:
	bit PPU_STATUS
	bpl wait_vblank

	;CLEAR all RAM to 0
	lda #0
	ldx #0

clear_ram:
	sta $0000,x
	sta $0100,x
	sta $0200,x
	sta $0300,x
	sta $0400,x
	sta $0500,x
	sta $0600,x
	sta $0700,x
	inx
	bne clear_ram

	;HIDE all sprites offscreen at Y = 255
	lda #255
	ldx #0
clear_oam:
	sta oam,x
	inx
	inx
	inx
	inx
	bne clear_oam

;WAIT for second vBlank
wait_vblank2:
	bit PPU_STATUS
	bpl wait_vblank2
	
	;NES is initialized
	;ENABLE NMI
	lda #%10001000
	sta PPU_CONTROL
    sta ppu_control_copy
    
	jmp main
.endproc

;*****************************************************************
; NMI
;*****************************************************************

.proc nmi
.include "C_Vblanc.s"
.endproc

;*****************************************************************
; CODE
;*****************************************************************

.proc main
.include "C_Start.s"
.include "C_Mainloop.s"
.endproc

;*****************************************************************
; Palette
;*****************************************************************

.segment "RODATA"
default_palette:
.byte $0F,$15,$26,$37 ; bg0 purple/pink
.byte $0F,$09,$19,$29 ; bg1 green
.byte $0F,$01,$11,$21 ; bg2 blue
.byte $0F,$00,$10,$30 ; bg3 greyscale
.byte $0F,$18,$28,$38 ; sp0 yellow
.byte $0F,$14,$24,$34 ; sp1 purple
.byte $0F,$1B,$2B,$3B ; sp2 teal
.byte $0F,$12,$22,$32 ; sp3 marine