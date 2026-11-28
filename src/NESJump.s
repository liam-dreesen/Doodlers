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
; MACRO'S
;*****************************************************************

.include "C_Macros.s"

;*****************************************************************
; OAM
;*****************************************************************

.segment "OAM"
oam: .res 256	; sprite OAM data

;*****************************************************************
; ZeroPage
;*****************************************************************

.segment "ZEROPAGE"
;;; !!!!!!!!!!!
;;; Pls keep how much is already used up (EDIT WHEN ADDING NEW VALUES HERE)
;;; !!!!!!!!!!!
;;; currently used up: [99 bytes (out of 255)]

nmi_ready: .res 1 ;NMI

temp_zp_byte0: .res 1 ; also useful for cmp statements
temp_zp_byte1: .res 1 
temp_zp_byte2: .res 1

param_to_pass: .res 1 ; to pass a parameter of choice ; pls before calling function push what was previously here to stack and after function call pull back from stack

return_address: .res 2

platform_chosen_nametable_ppu_adress_lb: .res 1 ;Set this to specify which nametable we will draw to
platform_chosen_nametable_ppu_adress_hb: .res 1
is_nametable_2_used: .res 1 ;For drawing

;NEVER EVER CHANGE THESE NUMBERS MANUALLY, READ FUCKING ONLY!!!!! ; jeez calm down
random_number_hb: .res 1
random_number_lb: .res 1

scroll_x: .res 1
scroll_y: .res 1
ppu_control_copy: .res 1

platform_array_nametable_1: .res AMOUNT_PLATFORMS_PER_NAMETABLE ; Important for physics the XXXXX is referring to the left most tile of the 3 tile width platform
platform_array_nametable_2: .res AMOUNT_PLATFORMS_PER_NAMETABLE

last_y_pos_prev_platform: .res 1 ; needed for randomization so game remains playable

; player position
player_x: .res 1
player_y: .res 1
player_y_decimal: .res 1 ; part after the comma, used for velocity
player_velocity: .res 1 ; players vertical, this is an unsigned int
player_velocity_decimal: .res 1 ; player velocity decimal, (after the comma)

;; player movement info byte
; S---ALNR (all the "-" bits can be used for anything else)
; R - 1 if player moves relative to the screen, 0 if player drags the screen
; N - 1 if the velocity of the player is negative
; L - 1 if player was last moving left, 0 if right (use this for sprite orientation)
; A - 1 is switch added nametable (switches from what nametable the scroll is being added)
; S - 1 if switch nametable (meaning that player is on a different nametable than the scroll)
player_movement: .res 1 ; use this variable to change player's movement behaviour
player_jump_timer: .res 1 ; timer to track how long does the player move along the screen

; input
input_buffer: .res 1 ; the input values from the controller


; FOR DEBUGGING
counter: .res 1 ; put any number to be displayed on the counter in hex

score: .res 2
score_copy: .res 2 ; copy of the score for calculations
score_mod10: .res 1 ; used to store the remainder when dividing by 10


game_info: .res 1 ; SsEe--PB:
;;                  	B - is pause button pressed
;;                  	P - is game paused
;;                  	e - is end screen needed to be drawn
;;                  	E - is end screen active
;;                  	s - is start screen needed to be drawn
;;                  	S - is start screen active


;;; refreshing platforms at runtime:
last_y_scroll_value_on_refresh: .res 1 ; keeps previous frames y scroll value, the difference between the last and current y value gets checked if new platform row refresh needed
refresh_platform_param: .res 1 ; -BNIIIII :
;;                                  B: is refreshing needed: (!= 0 ? yes : no)
;;                                  N: at what nametable: (== 0 ? nt1 : nt2)
;;                                  I: at what row? (just how int presented) [0 - 29] inclusive
refresh_row_buffer: .res (NAMETABLE_X_TILES + 2) ; buffer for transferring into ppu vram at vblanc ; +2 -> because first two bytes are hb and lb of where to write to
;;									b0: hb ppu vram to write to
;;									b1: lb ppu vram to write to
;;									b(2:(NAMETABLE_X_TILES - 1)): actual buffer

;ENEMIES 17 bytes
enemies_temp: .res 1; Used as a temporary byte for calculations
enemies_temp_1: .res 1; Used as a temporary byte for calculations
enemies_temp_2: .res 1; Used as a temporary byte for calculations
enemies_initialize_oam_adress: .res 2; This holds the oam adress I will write to for the enemies

enemies_in_scene: .res 1 ;xxxx x321 -> the numbers if 1 means the enemy is active in scene.
must_enemies_reverse_walk: .res 1 ;xxxx x321 -> decides whether to move left to right or right to left
enemies_old_scroll: .res 1 ;Holds the old scroll data, to move the enemies down

enemies_additional_x_offset: .res 1 ;For the right sprites an extra offset
enemies_additional_y_offset: .res 1 ;For the bottom sprites an extra offset

enemies_y_pos: .res 3 ;Holds the y position for all 3 enemies
enemies_x_pos: .res 3 ;Holds the x position for all 3 enemies

enemies_did_nametable_change: .res 1 ;Is 1 if the nametable changed
;END ENEMIES

;;; moving platforms: 3 byte
lowest_y_pos_moving_platforms: .res 1 ; byte that keeps track of the newest moving platforms y pos (if any), need this to avoid going over every platform in oam every frame (memory tradeoff is worth it)
moving_platforms_x_move_direction: .res 2 ; 2 bytes of which each bit keeps track of a platforms X move direction: 1 means right, 0 means left
										  ; in total 15 platforms supported -> this is a limitation on the amount of moving platforms in a single screen
;;; end moving platforms

; APU
sound_address: .res 2
oam_sprites_horizontal_flip_adress: .res 2;Put here the oam adress of a 2x2 tile when you want to horintally flip it. then call horizontal_flip_4_sprite

;*****************************************************************
; RAM
;*****************************************************************

.segment "BSS"
palette: .res 32 ;Current palette

;*****************************************************************
; Interrupt
;*****************************************************************

.segment "CODE"
irq:
	rti

;*****************************************************************
; Functions
;*****************************************************************

.segment "CODE"

.include "Vblanc/C_Vblanc_Functions.s"
.include "Start/C_Start_Functions.s"
.include "Mainloop/C_Mainloop_Functions.s"
.include "General/C_Random.s"
.include "General/C_Controller_Input.s"
.include "General/C_Counter.s"
.include "General/C_Start_Screen.s"
.include "General/C_Score.s"
.include "General/C_End_Screen.s"
.include "General/C_Enemy.s"
.include "General/C_MovingPlatform.s"
.include "General/C_Pause.s"
.include "Mainloop/C_Refresh_Row.s"
.include "General/C_Audio.s"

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

	;THIS IS ADDED SO WE START WITH THE START SCREEN
	jsr activate_start_screen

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
.include "Vblanc/C_Vblanc.s"
.endproc

;*****************************************************************
; CODE
;*****************************************************************

.proc main
.include "Start/C_Start.s"
.include "Mainloop/C_Mainloop.s"
.endproc

;*****************************************************************
; Palette
;*****************************************************************

.segment "RODATA"
default_palette:
; tile palletes
.byte BACKGROUND_COLOR_WHITE,$18,$28,GRID_COLOR_WHITE ; bg0 basic (green-yellow-ish)
.byte BACKGROUND_COLOR_WHITE,$09,$1A,$00 ; UNUSED
.byte BACKGROUND_COLOR_WHITE,$30,$30,$30 ; UNUSED 
.byte BACKGROUND_COLOR_WHITE,$30,$30,$30 ; UNUSED
; sprite palletes
.byte BACKGROUND_COLOR_WHITE,$18,$28,$38 ; sp0 yellow
; .byte BACKGROUND_COLOR_WHITE,$14,$24,$34 ; sp1 purple
.byte BACKGROUND_COLOR_WHITE,$01,$31,$21 ; sp1 blue
.byte BACKGROUND_COLOR_WHITE,$07,$16,$38 ; sp2 teal
.byte BACKGROUND_COLOR_WHITE,$12,$22,$32 ; sp3 marine

; start_screen_text:
press_start_text:
.byte "PRESS  START"
game_over_text:
.byte "GAME OVER", EXCLAMATION_MARK_ADDRESS
your_score_text:
.byte "YOUR SCORE", COLUMN_ADDRESS, "  "
; press_a_to_restart_text:
; .byte "PRESS START TO RESTART"

;;; Reason: To avoid extra long code for checking a bit at a position held by register Y
;;; Useage: lda bitmask, Y
;;;			and what_ever_you_want_the_bit_out_of_at_pos_y
bitmask:
.byte %00000001
.byte %00000010
.byte %00000100
.byte %00001000
.byte %00010000
.byte %00100000
.byte %01000000
.byte %10000000