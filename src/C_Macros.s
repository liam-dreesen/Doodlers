;*****************************************************************
; MACRO'S
;*****************************************************************

; ---------- PPU ----------
PPU_CONTROL = $2000 ; PPU Control Register 1 (Write)
PPU_MASK = $2001 ; PPU Control Register 2 (Write)
PPU_STATUS = $2002; PPU Status Register (Read)
OAM_ADDRESS = $2003 ; PPU SPR-RAM Address Register (Write)
OAM_DATA = $2004 ; PPU SPR-RAM I/O Register (Write)
PPU_SCROLL = $2005 ; PPU VRAM Address Register 1 (Write)
PPU_ADDRESS = $2006 ; PPU VRAM Address Register 2 (Write)
PPU_DATA = $2007 ; VRAM I/O Register (Read/Write)
OAM_DMA = $4014 ; Sprite DMA Register
; set background color at $3F00

; ---------- APU ----------
APU_DM_CONTROL = $4010 ; APU Delta Modulation Control Register (Write)
APU_CLOCK = $4015 ; APU Sound/Vertical Clock Signal Register (Read/Write)

; ---------- JOYPADS ----------
JOYPAD1 = $4016 ; Joypad 1 (Read/Write) aka controller 1
JOYPAD2 = $4017 ; Joypad 2 (Read/Write) aka controller 2

; ---------- GAMEPADS ----------
PAD_A      = %00000001
PAD_B      = %00000010
PAD_SELECT = %00000100
PAD_START  = %00001000
PAD_UP     = %00010000
PAD_DOWN   = %00100000
PAD_LEFT   = %01000000
PAD_RIGHT  = %10000000

; ---------- NAMETABLES ----------
PPU_NAMETABLE_ONE_START = $2000
PPU_NAMETABLE_TWO_START = $2800
NAMETABLE_1_ATRIBUTE_hb = $23
NAMETABLE_1_ATRIBUTE_lb = $C0
NAMETABLE_2_ATRIBUTE_hb = $2B
NAMETABLE_2_ATRIBUTE_lb = $C0

ATRIBUTE_TABLE_AMOUNT = 64
NAMETABLE_X_TILES = 32
NAMETABLE_Y_TILES = 30

; ---------- PLAYER ----------
PLAYER_WIDTH = 12 ; player width in pixels (not 16, because player sprite's body is only 12 pixels, other 4 are for the mouth)
PLAYER_HEIGHT = 16

GRAVITY = 15 ; this is on the decimal so the fastest you can accelatate down is 256 aka 1 pixel a frame
START_SCROLL_ON_Y = 120 ; the y position at which player stops relative movement and starts dragging the screen
START_SCROLL_ON_Y_2 = 80 ; same thing as above only for 2 player mode to it scrolls later

JUMP_ANIMATION_TIME = 25 ; reminder that this is frames. needs to be higher than 1!

; ---------- PLATFORMS ----------
    ;;;; PLATFORM BYTE: ATTXXXXX -> A = active, T = type, XXXXX position in nametable column
    AMOUNT_PLATFORMS_PER_NAMETABLE = 30

    ;; platforms types
    PLATFORM_TYPE_NORMAL = %01000000 ;; TT == 10 -> collideable, normal
    PLATFORM_TYPE_CLOUD = %01100000 ;; TT == 11 -> collideable, cloud
    PLATFORM_TYPE_TRANSPARENT = %00000000 ;; TT == 0_ -> non collideable, transparent
    PLATFORM_TYPE_TRAMPOLINE = %00100000 ;; TT == 01 -> trampoline, jumps higher

    ;; Tile indeces platforms & items
    TILE_INDEX_START_NORMAL_PLATFORM = $01
    TILE_INDEX_START_TRANSPARENT_PLATFORM = $04
    TILE_INDEX_START_CLOUD_PLATFORM = $09
    TILE_INDEX_START_TRAMPOLINE_PLATFORM = $20
    TILE_INDEX_SPRING_ITEM = $30
    TILE_INDEX_START_MOVING_PLATFORM = $30 ; keep in mind this is in the sprites part of the chr

    PLATFORM_WIDTH = $03 ; amount of tiles per platform in x - direction
    WEIGHT_PLATFORM_ACTIVE_BIT = 70 ; weight in percentage to calculate randomly wether platform should be active or not
                                    ; 0 = 0%
                                    ; 255 = 100%

    ; The minimum distance between platforms for rendering at runtime
    ; Needed for keeping the game playable when random sets too many inactive -> if this distance between 2 inactive platforms reaches this
    ; how to interpret e.g. 4: The fourth platform after the last active one will be active (so in between is a gap of 3 non active platforms)
    PLATFORM_Y_DISTANCE_THRESHOLD = 4; (in tiles (so * 8 in pixels)) ; needed for making game playable and not setting two platforms to far apart on y pos

    WEIGHT_PLATFORM_TRANSPARENT = 70 ; weight in percentage for how many INACTIVE PLATFORMS are drawn as transparent platforms
                                    ; 0 = 0%
                                    ; 255 = 100%
    
    WEIGHT_NORMAL_PLATFORM_TO_CLOUD = 20 ; weight in percentage for normal active platform to be converted into a cloud type platform upon creating in the platform_arrays
                                    ; 0 = 0%
                                    ; 255 = 100%
    WEIGHT_NORMAL_PLATFORM_TO_TRAMPOLINE = 7 ; weight in percentage for normal active platform to be converted into a cloud type platform upon creating in the platform_arrays
                                    ; 0 = 0%
                                    ; 255 = 100%

    WEIGHT_MOVING_PLATFORM = 10 ; weight in percentage for a new moving platform to spawn (keep in mind the min distance between moving platforms and the min score needed for spawning moving platforms)
                                    ; 0 = 0%
                                    ; 255 = 100%

    ;WEIGHT_SPRING_PLATFORM = 20 ; weight in percentage for normal or cloud platform to contain a spring
                                    ; 0 = 0%
                                    ; 255 = 100%

    START_SCREEN_TILE = $08

    ; amount of rows above current viewport top to refresh tiles at (in rows, not in pixels), range: [0,32] inclusive
    PLATFORM_REFRESH_Y_ROW_OFFSET = 5 ; THIS IS NOT THE MINIMUM DISTANCE BETWEEN TILES FOR REFRESH

    ;;;; MOVING PLATFORMS
    AMOUNT_MOVING_PLATFORMS = 4 ;; Max (inclusive) limit is 16, look at zp: moving_platforms_x_move_direction (is 2 bytes long, and thus supports 16 platforms)
    LENGTH_MOVING_PLATFORM = 3 ; length in tiles for one moving platform (will be the amount of sprite one moving platform takes up)
    START_SPRITE_MOVING_PLATFORM_CHR = 48 ; the tile in the chr where the moving platform's data starts
    START_SPRITE_INDEX_MOVING_PLATFORM_OAM = 36 ; reserving sprite index 20 - 22 in oam for the (first?) moving platform
    PALETTE_MOVING_PLATFORM = 1 ; based on sprite palette defined in NESJump.s
    OAM_ACCESS_Y_POS = 0
    OAM_ACCESS_SPRITE = 1
    OAM_ACCESS_PALETTE = 2
    OAM_ACCESS_X_POS = 3

    MIN_DISTANCE_BETWEEN_MOVING_PLATFORMS = 32 ; (in pixels) ; min distance is exclusive (so as soon as the distance reaches MIN_DISTANCE_BETWEEN... + 1 a moving platform can be added)
    MIN_SCORE_MOVING_PLATFORMS_APPEAR_HB = 0 ; high byte of min score for moving platform to appear

    LINEAR_X_SPEED_MOVING_PLATFORM = 1 ; in pixels per frame
    ;;;;
; ---------- END OF PLATFORMS ----------

; ---------- START OF PARTICLES ----------
    TOTAL_AMOUNT_PARTICLES = 8
    OAM_SPRITE_INDEX_PARTICLES = 28 ; do not set to 60
    CHR_SPRITE_INDEX_PARTICLE_BIG = $12
    CHR_SPRITE_INDEX_PARTICLE_SMALL = $13
    TOTAL_TIME_PARTICLES_ON_SCREEN = 180
    PALLETE_PARTICLES_PLAYER_1 = 2
    PALLETE_PARTICLES_PLAYER_2 = 1
    PARTICLES_SPEED_BIG = 2
    PARTICLES_SPEED_SMALL = 1
    PARTICLES_SPEED_FALLING = 2
; ---------- END OF PARTICLES ----------

; ---------- TEXT ----------
NAME_START_SCREEN_GAME_HORIZONTAL_LENGTH = 8
NAME_START_SCREEN_GAME_START_TILE = 12

NAME_START_SCREEN_GAME_POSITION_HB = $20
NAME_START_SCREEN_GAME_POSITION_LB = $8C

PLAYER_WON_TEXT_LENGTH = 13
PLAYER_WON_TEXT_HB = $21
PLAYER_WON_TEXT_LB = $A7
PLAYER_WON_SPRITE_Y = 98
PLAYER_WON_SPRITE_X = 174

; ---------- SELECTION BUTTONS ----------
    ; start screen
START_SCREEN_BUTTONS_POS_ROW_1_HB = $21
START_SCREEN_BUTTONS_POS_ROW_1_LB = $4C
START_SCREEN_BUTTONS_ROW_1_LENGTH = 8

START_SCREEN_BUTTONS_POS_ROW_2_HB = $21
START_SCREEN_BUTTONS_POS_ROW_2_LB = $6B
START_SCREEN_BUTTONS_ROW_2_LENGTH = 10

START_SCREEN_BUTTONS_POS_ROW_3_HB = $21
START_SCREEN_BUTTONS_POS_ROW_3_LB = $8B
START_SCREEN_BUTTONS_ROW_3_LENGTH = 10

START_SCREEN_BUTTONS_POS_ROW_4_HB = $21
START_SCREEN_BUTTONS_POS_ROW_4_LB = $AB
START_SCREEN_BUTTONS_ROW_4_LENGTH = 10

START_SCREEN_BUTTONS_POS_ROW_5_HB = $21
START_SCREEN_BUTTONS_POS_ROW_5_LB = $CB
START_SCREEN_BUTTONS_ROW_5_LENGTH = 10

START_SCREEN_BUTTONS_POS_ROW_6_HB = $21
START_SCREEN_BUTTONS_POS_ROW_6_LB = $EC
START_SCREEN_BUTTONS_ROW_6_LENGTH = 8

START_SCREEN_BUTTONS_POS_ROW_7_HB = $22
START_SCREEN_BUTTONS_POS_ROW_7_LB = $0C
START_SCREEN_BUTTONS_ROW_7_LENGTH = 8

    ; end screen
END_SCREEN_BUTTONS_POS_ROW_1_HB = $22
END_SCREEN_BUTTONS_POS_ROW_1_LB = $0C
END_SCREEN_BUTTONS_ROW_1_LENGTH = 8

END_SCREEN_BUTTONS_POS_ROW_2_HB = $22
END_SCREEN_BUTTONS_POS_ROW_2_LB = $2B
END_SCREEN_BUTTONS_ROW_2_LENGTH = 10

END_SCREEN_BUTTONS_POS_ROW_3_HB = $22
END_SCREEN_BUTTONS_POS_ROW_3_LB = $4B
END_SCREEN_BUTTONS_ROW_3_LENGTH = 10

END_SCREEN_BUTTONS_POS_ROW_4_HB = $22
END_SCREEN_BUTTONS_POS_ROW_4_LB = $6B
END_SCREEN_BUTTONS_ROW_4_LENGTH = 10

END_SCREEN_BUTTONS_POS_ROW_5_HB = $22
END_SCREEN_BUTTONS_POS_ROW_5_LB = $8B
END_SCREEN_BUTTONS_ROW_5_LENGTH = 10

; ---------- TILES ----------
EXCLAMATION_MARK_ADDRESS = $5B
COLUMN_ADDRESS = $5C
TILE_NUMBERS_START = $60
TILE_HEIGHT = 8 ; height of a tile

; ---------- SCORE ----------
SPRITES_NUMBERS_START = $20 ; numbers tile indecies start
SCORE_X = 11 ; score left x position
SCORE_Y = 10 ; score top y position
SCORE_OAM_INDEX = 0 ; score first sprite oam index (position)
SCORE_PALETTE = 1 ; palette used for the score
SCORE_DIGITS_COUNT = 5 ; how much digits does the score have

HIGHSCORE_AMOUNT_LETTERS = 13
HIGHSCORE_HB_POSITION = $21
HIGHSCORE_LB_POSITION = $87

; ---------- PAUSE ----------
PAUSE_SPRITE_TILE_INDEX = $10
PAUSE_SPRITE_OAM_INDEX = 5
PAUSE_SPRITE_PALETTE = 1
PAUSE_SPRITE_X = 240
PAUSE_SPRITE_Y = 10


; ---------- PALLETTES AND COLORS ----------
BACKGROUND_COLOR_WHITE = $30 ; 37 for beige/yellow
GRID_COLOR_WHITE = $37 ; 27 for brown
BACKGROUND_COLOR_YELLOW = $37
GRID_COLOR_YELLOW = $27
BASIC_PALETTE_WHITE = %00000000 ;The palettes for the base background in the start screen
BASIC_PALETTE_YELLOW = %01010101 ;The palettes for the base background in the start screen

; ---------- ENEMIES ----------
MAX_AMOUNT_ENEMIES = 2 ;3 ENEMIES but start the count from 0, easier for calculations
ENEMIES_HB_SPAWN_CHECK = %01100110
ENEMIES_LB_SPAWN_CHECK = %00101011

ENEMY_PALETTE = $02
ENEMY_TILE = 4
ENEMY_MOVE_SPEED = 1

JITTER_FRAME_COUNT = 2

; ---------- APU & AUDIO ----------
APU_PULSE1 = $4000
APU_PULSE2 = $4004
APU_TRIANGLE = $4008
APU_NOISE = $400C
APU_STATUS = $4015
APU_FRAMECOUNTER = $4017
