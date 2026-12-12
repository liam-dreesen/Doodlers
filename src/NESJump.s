;*****************************************************************
; Header
;*****************************************************************

.segment "HEADER"
INES_MAPPER = 0 ; 0 = NROM
INES_MIRROR = 0 ; 0 = horizontal mirroring, 1 = vertical mirroring
INES_SRAM   = 1 ; 1 = battery backed SRAM at $6000-7FFF

.byte 'N', 'E', 'S', $1A ; ID 
.byte $02 ; 16k PRG bank count
.byte $01 ; 8k CHR bank count
.byte INES_MIRROR | (INES_SRAM << 1) | ((INES_MAPPER & $f) << 4)
.byte (INES_MAPPER & %11110000)
.byte $01 ; 8 KB SRAM
.byte $0, $0, $0, $0, $0, $0, $0 ; padding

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
;;; currently used up: [182 bytes (out of 255)]
;;; !!!!!!!!!!!

nmi_ready: .res 1 ;NMI

available_oam: .res 1 ; the next available sprite (oam) spot starting at 0 to be self increased when adding a sprite

temp_zp_byte0: .res 1 ; also useful for cmp statements
temp_zp_byte1: .res 1 
temp_zp_byte2: .res 1

correct_amount_scrolled: .res 1

return_address: .res 2

platform_chosen_nametable_ppu_adress_lb: .res 1 ;Set this to specify which nametable we will draw to
platform_chosen_nametable_ppu_adress_hb: .res 1
is_nametable_2_used: .res 1 ;For drawing

;NEVER EVER CHANGE THESE NUMBERS MANUALLY, READ FUCKING ONLY!!!!! ; jeez calm down
random_number_hb: .res 1
random_number_lb: .res 1

; ASK - delete scroll_x
scroll_x: .res 1
scroll_y: .res 1
ppu_control_copy: .res 1

platform_array_nametable_1: .res AMOUNT_PLATFORMS_PER_NAMETABLE ; Important for physics the XXXXX is referring to the left most tile of the 3 tile width platform
platform_array_nametable_2: .res AMOUNT_PLATFORMS_PER_NAMETABLE

last_y_pos_prev_platform: .res 1 ; needed for randomization so game remains playable

; ---------- START PLAYERS ----------

; player position, first byte always player1 second player2
current_player_logic: .res 1 ; either 0 or 1 depending on which player the logic is for (usually tranfer this value to X to do , X)
players_x: .res 2
players_y: .res 2
players_y_decimal: .res 2 ; part after the comma, used for velocity
players_velocity: .res 2 ; players vertical, this is an unsigned int
players_velocity_decimal: .res 2 ; player velocity decimal, (after the comma)

; use this variable to change player's movement behaviour
players_movement: .res 2 ; S--JALNR:
;					R - 1 if player moves relative to the screen, 0 if player drags the screen
;					N - 1 if the velocity of the player is negative
;					L - 1 if player was last moving left, 0 if right (use this for sprite orientation)
;					A - 1 is switch added nametable (switches from what nametable the scroll is being added)
;					J - jump bit for animation, gets put to 1 if jumping sprite is needed loading, used for the animation of the player, auto turns off
;					S - 1 if switch nametable (meaning that player is on a different nametable than the scroll)

players_jump_animation_timer: .res 2 ; when the J bit is put to 1 its gonna start counting down from whatever chosen number to 0,
									 ; when it hits 0 it gonna load the normal sprite again and set J to 0

; input
input_buffers: .res 2 ; the input values from the controllers, first byte player 1 second player 2
old_input_buffers: .res 2 ; the old player input from previous frame

died_player: .res 1; If 0, player 1 died, if 1 then player 2 died
; ---------- END PLAYERS ----------

score: .res 2
score_digits_base_10: .res 2;Used to get the digits of score or highscore in base 10
score_copy: .res 2 ; copy of the score for calculations
score_mod10: .res 1 ; used to store the remainder when dividing by 10

game_info: .res 1 ; SsEeMTP-:
;					P - is game paused
;					T - two player mode active
;					M - is music muted
;					e - is end screen needed to be drawn
;					E - is end screen active
;					s - is start screen needed to be drawn
;					S - is start screen active

select_info: .res 1 ; ---MSXXX
;					X - position of which button we are on: first, second, third option/position
;					X - "  "
;					X - "  "
;					S - switch to new position ( turns then all into a | and then the correct one into a > )(gets turned off again afterwards)
;					M - mute switch happened (toggles start screen text mute <-> unmute)(gets turned off again afterwards)
;					/ - 
;					/ - 
;					/ - 


selection_buttons_positions: .res 16 ; first stored the HB then LB
selection_buttons_amount: .res 1 ; amount if buttons active in scene

;;; refreshing platforms at runtime:
last_y_grid_value_on_refresh: .res 1 ; keeps the last y tile index of a refreshed platform row (needed for refreshing platforms at runtime)
refresh_platform_param: .res 1 ; -BNIIIII : 
;					I: at what row? (just how int presented) [0 - 29] inclusive
;					N: at what nametable: (== 0 ? nt1 : nt2)
;					B: is refreshing needed: (!= 0 ? yes : no)
refresh_row_buffer: .res (NAMETABLE_X_TILES + 2) ; buffer for transferring into ppu vram at vblanc ; +2 -> because first two bytes are hb and lb of where to write to
;					b0: hb ppu vram to write to
;					b1: lb ppu vram to write to
;					b(2:(NAMETABLE_X_TILES - 1)): actual buffer

; ---------- START ENEMIES ----------
enemies_temp: .res 1; Used as a temporary byte for calculations
enemies_temp_1: .res 1; Used as a temporary byte for calculations
enemies_temp_2: .res 1; Used as a temporary byte for calculations
enemies_initialize_oam_adress: .res 2; This holds the oam adress I will write to for the enemies

enemies_in_scene: .res 1 ;xxxx x321 -> the numbers if 1 means the enemy is active in scene.
enemies_in_scene_last: .res 1
must_enemies_reverse_walk: .res 1 ;xxxx x321 -> decides whether to move left to right or right to left
enemies_old_scroll: .res 1 ;Holds the old scroll data, to move the enemies down

enemies_additional_x_offset: .res 1 ;For the right sprites an extra offset
enemies_additional_y_offset: .res 1 ;For the bottom sprites an extra offset

enemies_y_pos: .res 3 ;Holds the y position for all 3 enemies
enemies_x_pos: .res 3 ;Holds the x position for all 3 enemies

enemies_did_nametable_change: .res 1 ;Is 1 if the nametable changed
enemy_jitter_frame_count: .res 1; holds wether the enemy jitters this frame or not.
; ---------- END ENEMIES ----------

; ---------- START MOVING PLATFORMS ----------
lowest_y_pos_moving_platforms: .res 1 ; byte that keeps track of the newest moving platforms y pos (if any), need this to avoid going over every platform in oam every frame (memory tradeoff is worth it)
moving_platforms_x_move_direction: .res 2 ; 2 bytes of which each bit keeps track of a platforms X move direction: 1 means right, 0 means left
										  ; in total 15 platforms supported -> this is a limitation on the amount of moving platforms in a single screen
; ---------- END MOVING PLATFORMS ----------

; ---------- START PARTICLES ----------
particles_timer: .res 1 ; timer to keep track of how long particles should stay on screen
;---------- END PARTICLES ----------

; APU
sound_address: .res 2
oam_sprites_horizontal_flip_adress: .res 2;Put here the oam adress of a 2x2 tile when you want to horintally flip it. then call horizontal_flip_4_sprite


; FOR DEBUGGING
counter: .res 1 ; put any number to be displayed on the counter in hex

;*****************************************************************
; RAM
;*****************************************************************

.segment "BSS"
palette: .res 32 ;Current palette

;*****************************************************************
; SRAM
;*****************************************************************

.segment "SAVE"
init_text: .res 4 ;Used to initialize the sram, to check whther it is the first start up or nor.
highscore: .res 2 ;Holds the highscore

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
.include "General/C_Highscore.s"
.include "General/C_MovingPlatform.s"
.include "General/C_Pause.s"
.include "Mainloop/C_Refresh_Row.s"
.include "General/C_Audio.s"
.include "General/C_Player.s"
.include "General/C_Particles.s"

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
	;THIS IS ADDED TO INITIALIZE THE SRAM
	jsr initialize_sram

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
; ---------- TILE PALETTES ----------
.byte BACKGROUND_COLOR_WHITE,$18,$28,GRID_COLOR_WHITE ; bg0 basic (green-yellow-ish)
.byte BACKGROUND_COLOR_WHITE,$09,$1A,$00 ; UNUSED
.byte BACKGROUND_COLOR_WHITE,$30,$30,$30 ; UNUSED 
.byte BACKGROUND_COLOR_WHITE,$30,$30,$30 ; UNUSED

; ---------- SPRITE PALETTES ----------
.byte BACKGROUND_COLOR_WHITE,$18,$28,$38 ; 
.byte BACKGROUND_COLOR_WHITE,$01,$31,$21 ; 
.byte BACKGROUND_COLOR_WHITE,$07,$16,$38 ; 
.byte BACKGROUND_COLOR_WHITE,$12,$22,$32 ; 

; ---------- START SCREEN BUTTONS ----------
start_screen_butons_row_1:			.byte      $70, $70, $70, $70, $70, $70, $70, $70 ; 		" ________ "
start_screen_butons_row_2:			.byte $81, $40, $40, 'S', 'O', 'L', 'O', $40, $40, $73 ; 	">  SOLO  |"
start_screen_butons_row_3:			.byte $74, $80, $80, $80, $80, $80, $80, $80, $80, $75 ; 	"'========'"
start_screen_butons_row_4:			.byte $72, $40, 'B', 'A', 'T', 'T', 'L', 'E', $40, $73 ; 	"| BATTLE |"
start_screen_butons_row_5:			.byte $74, $71, $80, $80, $80, $80, $80, $80, $71, $75 ; 	"'-======-'"
start_screen_butons_row_6_mute:		.byte      $72, $40, 'M', 'U', 'T', 'E', $40, $73 ; 		" | MUTE | "
start_screen_butons_row_6_unmute:	.byte      $72, 'U', 'N', 'M', 'U', 'T', 'E', $73 ; 		" |UNMUTE| "
start_screen_butons_row_7:			.byte      $74, $71, $71, $71, $71, $71, $71, $75 ;			" '------' "

; ---------- END SCREEN BUTTONS ----------
end_screen_butons_row_1: .byte      $70, $70, $70, $70, $70, $70, $70, $70 		; " ________ "
end_screen_butons_row_2: .byte $81, $40, 'R', 'E', 'P', 'L', 'A', 'Y', $40, $73 ; "> REPLAY |"
end_screen_butons_row_3: .byte $74, $80, $80, $80, $80, $80, $80, $80, $80, $75 ; "'========'"
end_screen_butons_row_4: .byte $72, $40, $40, 'H', 'O', 'M', 'E', $40, $40, $73 ; "|  HOME  |"
end_screen_butons_row_5: .byte $74, $71, $71, $71, $71, $71, $71, $71, $71, $75 ; "'--------'"

; ---------- OTHER TEXT ----------
game_over_text:		.byte "GAME OVER", EXCLAMATION_MARK_ADDRESS
your_score_text:	.byte "YOUR SCORE", COLUMN_ADDRESS, "  "
highscore_text:		.byte "HIGHSCORE", COLUMN_ADDRESS, "    "

player_1_won_text:	.byte "PLAYER ", $61, " WON", COLUMN_ADDRESS
player_2_won_text:	.byte "PLAYER ", $62, " WON", COLUMN_ADDRESS

; ---------- OTHER ----------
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