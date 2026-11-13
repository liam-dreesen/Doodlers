;*****************************************************************
; Functions
;*****************************************************************
.segment "ZEROPAGE"
;TEMPORARY SO I CAN SEE ALL MY RAM STUFF

enemies_temp: .res 1; Used as a temporary byte for calculations
enemies_initialize_oam_adress: .res 2; This holds the oam adress I will write to for the enemies

enemies_in_scene: .res 1 ;xxxx x321 -> the numbers if 1 means the enemy is active in scene.

.segment "CODE"
;TEMPORARY SO I CAN SEE ALL CONSTANTS

.proc initialize_enemy_sprites
;Sets the tile and pallete data for all the enemy sprites

ldx #0 ;We will need 0 for the indirect adressing
ldy #0 ;Loop idx
stx enemies_temp ;Store 0 in here to reset

loop:
;TOPLeft CORNER
lda #<(oam + (4 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (4 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TOPLEFT_TILE;Load our tile
sta (enemies_initialize_oam_adress) ,y ;Store the tile at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;load the adress lower byte back
clc ;Clear carry
adc #1 ;Add 1, this we will be the next adress of the current sprite, for the pallete
sta enemies_initialize_oam_adress;Store the adress back to the lower byte

lda enemies_initialize_oam_adress + 1 ;load the higher byte in A
adc #0 ;Add the carry
sta enemies_initialize_oam_adress + 1 ;Store it back

lda #ENEMY_PALETTE ;Load the pallete
sta (enemies_initialize_oam_adress) ,y ;store the pallete
;END

;TOPRIGHT CORNER
lda #<(oam + (5 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (5 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TOPLEFT_TILE + 1;Load our tile
sta (enemies_initialize_oam_adress) ,y ;Store the tile at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;load the adress lower byte back
clc ;Clear carry
adc #1 ;Add 1, this we will be the next adress of the current sprite, for the pallete
sta enemies_initialize_oam_adress;Store the adress back to the lower byte

lda enemies_initialize_oam_adress + 1 ;load the higher byte in A
adc #0 ;Add the carry
sta enemies_initialize_oam_adress + 1 ;Store it back

lda #ENEMY_PALETTE ;Load the pallete
sta (enemies_initialize_oam_adress) ,y ;store the pallete
;END

;BOTTOMLEFT CORNER
lda #<(oam + (6 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (6 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TOPLEFT_TILE + 2;Load our tile
sta (enemies_initialize_oam_adress) ,y ;Store the tile at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;load the adress lower byte back
clc ;Clear carry
adc #1 ;Add 1, this we will be the next adress of the current sprite, for the pallete
sta enemies_initialize_oam_adress;Store the adress back to the lower byte

lda enemies_initialize_oam_adress + 1 ;load the higher byte in A
adc #0 ;Add the carry
sta enemies_initialize_oam_adress + 1 ;Store it back

lda #ENEMY_PALETTE ;Load the pallete
sta (enemies_initialize_oam_adress) ,y ;store the pallete
;END

;BOTTOMRIGHT CORNER
lda #<(oam + (7 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (7 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TOPLEFT_TILE + 3;Load our tile
sta (enemies_initialize_oam_adress) ,y ;Store the tile at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;load the adress lower byte back
clc ;Clear carry
adc #1 ;Add 1, this we will be the next adress of the current sprite, for the pallete
sta enemies_initialize_oam_adress;Store the adress back to the lower byte

lda enemies_initialize_oam_adress + 1 ;load the higher byte in A
adc #0 ;Add the carry
sta enemies_initialize_oam_adress + 1 ;Store it back

lda #ENEMY_PALETTE ;Load the pallete
sta (enemies_initialize_oam_adress) ,y ;store the pallete
;END

cpx #MAX_AMOUNT_ENEMIES ;Check if we went over all the enemy's
beq end
    inx ;If not, increment our loop idx
    lda enemies_temp ;Load our current adress adition
    clc ;Clear carry
    adc #16 ;Add 16, so the next 4 sprites for the enemy
    sta enemies_temp ;Store it back
    jmp loop

end:
rts
.endproc

.proc reset_enemies

rts
.endproc

.proc spawn_enemy
;We will check a random number compared to a predefined one
;If it is the same, we will spawn an enemy and activate it

;CREATE RANDOM NUMBER TO DECIDE WHETHER TO SPAWN ONE
jsr create_random_number

lda random_number_hb ;Loads the random hb
and #ENEMIES_HB_SPAWN_CHECK ;And it with out byte chich decides whether to spawn one
cmp #ENEMIES_HB_SPAWN_CHECK ;Compare it with our original, if it is equall do the same for the lb -> both correct -> spawn
bne end

lda random_number_lb
and #ENEMIES_LB_SPAWN_CHECK
cmp #ENEMIES_LB_SPAWN_CHECK
bne end

;ENABLE THE ENEMY IN THE BITS
ldx #0 ;Set the loop idx to 0
lda enemies_in_scene ;The bits that contain whether enemies are active: xxxx x321

loop_find_empty_spot: ;The loop that finds an empty spot in 0000 0001 -> this case the 2nd byte
lsr a ;Shift the bits to the right to get the end one 0000 0001 -> 0000 0000 -> first spot not available
bcc set_correct_bit ;Is the carry 0, set the bit active
    cpx #MAX_AMOUNT_ENEMIES ;Compare whether we have gone over all the enemies
    beq end ;If so, end this
        inx ;Increment our loop idx
        JMP loop_find_empty_spot ;If not look further through the bytes for one we can activate

set_correct_bit:
lda #%00000001 ;Base byte, this is used to do AND

loop_set_enemy_active: ;0000 0001 -> we want to actvate second byte -> 0000 0010 in A -> AND this
cpx #0 ;Check whether our loop is 0
beq set_enemy_active ;If so, set the current bit to 1
    asl ;If not shift the bit to the left to activate the correct bit
    dex ;Decrement our loop idx
    jmp loop_set_enemy_active ;continue loop to get the bit we want to activate

set_enemy_active:
sta enemies_temp ;We put the byte we will AND with in a temporary
lda enemies_in_scene ;We load the byte which holds which enemies are active
eor enemies_temp ;We AND it with the shifted but in our temp
sta enemies_in_scene ;We store it back into the byte

jsr reset_enemy

end:
rts
.endproc

.proc reset_enemy

lda enemies_in_scene
and #%00000001
cmp #%00000001
bne next

lda #0
sta oam + (4 * 4) + 0

lda #0
sta oam + (5 * 4) + 0

lda #8
sta oam + (5 * 4) + 3

lda #8
sta oam + (6 * 4) + 0

lda #8
sta oam + (7 * 4) + 0

lda #8
sta oam + (7 * 4) + 3

next:
lda enemies_in_scene
and #%00000010
cmp #%00000010
bne then

lda #16
sta oam + (8 * 4) + 0

lda #16
sta oam + (9 * 4) + 0

lda #8
sta oam + (9* 4) + 3

lda #24
sta oam + (10 * 4) + 0

lda #24
sta oam + (11* 4) + 0

lda #8
sta oam + (11 * 4) + 3

then:
lda enemies_in_scene
and #%00000100
cmp #%00000100
bne end

lda #32
sta oam + (12 * 4) + 0

lda #32
sta oam + (13 * 4) + 0

lda #8
sta oam + (13* 4) + 3

lda #40
sta oam + (14 * 4) + 0

lda #40
sta oam + (15* 4) + 0

lda #8
sta oam + (15 * 4) + 3

end:
rts
.endproc

.proc enemy_update
;Goes over all the update functions, the name speaks for itself

jsr enemys_move_vertical
jsr enemys_move_horizontal
jsr enemys_collision_character
jsr enemys_out_of_screen

rts
.endproc


.proc enemys_move_vertical

rts
.endproc

.proc enemys_move_horizontal

rts
.endproc

.proc enemys_collision_character

rts
.endproc

.proc enemys_out_of_screen

rts
.endproc


