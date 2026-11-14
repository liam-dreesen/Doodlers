;*****************************************************************
; Functions
;*****************************************************************
.segment "ZEROPAGE"
;TEMPORARY SO I CAN SEE ALL MY RAM STUFF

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

.segment "CODE"
;TEMPORARY SO I CAN SEE ALL CONSTANTS

.proc initialize_enemy_sprites
;Sets the tile and pallete data for all the enemy sprites

ldx #0 ;Loop dx
ldy #0 ;We will need 0 for the indirect adressing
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
;Reset all the enemies, when you go from start to gameplay loop

;Set an addtional offset the to right sprites and bottom sprites, in this case none, we want every tile on the same pos
lda #0
sta enemies_additional_x_offset
sta enemies_additional_y_offset
;End

ldx #0 ;The loop idx
lda #%00000001 ;The bit we will use to check whether the enemy's enabled
sta enemies_temp ;Store it in the temporary

loop:
cpx #MAX_AMOUNT_ENEMIES + 1;Check if we went over all the enemies
beq end ;If we did go to the end
    lda #0
    sta enemies_x_pos,X
    lda #255
    sta enemies_y_pos, x
    jsr move_enemy_oam

    inx ;Increment loop idx
    lda enemies_temp ;load the enable bit
    asl ;Move to the left
    sta enemies_temp ;Store it back
    jmp loop ;Continue the loop

end:
lda #0
sta enemies_in_scene
sta must_enemies_reverse_walk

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
txa ;Store our x idx in y, we need this idx to set the x,y position to 0
tay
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
;Sets the enemies position back to 0, rely's on the fact that y holds the idx of the enemy and enemies_temp holds the anble bit

;Set the enemies position back to 0
lda #0 
sta enemies_x_pos, y
sta enemies_y_pos, y
;End

;Set it so the character moves from left to right
lda enemies_temp ;load the able byte
and must_enemies_reverse_walk ;Check if the character we want to enable, his direction is from right to left
cmp enemies_temp ;Check if its equal
bne end ;If it is NOT equall it is already 0 so end
    lda must_enemies_reverse_walk ;If it is 1 we must disable that bit so load the direction byte
    eor enemies_temp ;eor with our enable byte which will make the direction byte 0
    sta must_enemies_reverse_walk ;Store it back

end:
rts
.endproc

.proc enemy_update
;Goes over all the update functions, the name speaks for itself

jsr enemys_move
jsr enemys_collision_character
jsr enemys_out_of_screen

rts
.endproc


.proc enemys_move
;Moves the enemy's Y position based on the scroll previous and current position

;Set an addtional offset the to right sprites and bottom sprites
lda #8
sta enemies_additional_x_offset
sta enemies_additional_y_offset
;End

ldx #0 ;The loop idx
lda #%00000001 ;The bit we will use to check whether the enemy's enabled
sta enemies_temp ;Store it in the temporary

loop:
cpx #MAX_AMOUNT_ENEMIES + 1;Check if we went over all the enemies
beq end ;If we did go to the end
    lda enemies_temp ;If not load the current enable bit
    and enemies_in_scene ;Check whether it is enabled if the resul is enemies_temp, it is enabled
    cmp enemies_temp ;
    beq move_enemy ;Its enabled so do some move magic
    
    set_next_iteration:
        inx ;Increment loop idx
        lda enemies_temp ;load the enable bit
        asl ;Move to the left
        sta enemies_temp ;Store it back
        jmp loop ;Continue the loop

move_enemy:
;IMPORTANT, you cannot change x here or enemies_temp !!!! these are back in the iteration
jsr move_enemy_Y_position ;This moves the y position of the character
jsr move_enemy_X_position ;This moves the x position of the character
jsr move_enemy_oam ;This puts their position in oam
jmp set_next_iteration ;do the next iteration logic

end:
rts
.endproc

.proc move_enemy_Y_position
;This moves Y position of the character based on the scroll

lda enemies_old_scroll ;loads the old scroll
sec ;set the carry
sbc scroll_y ;subtract the current scroll from it -> this way because it gives us a down "vector" not a up one
sta enemies_temp_1 ;Store in temp 1

lda enemies_y_pos,x ;load the current y pos for enemy
clc ;Clear the carry
adc enemies_temp_1 ;add the scroll position differences
sta enemies_y_pos,x ;store the y pos

rts
.endproc

.proc move_enemy_oam
;This puts their Y position in oam
lda #0
ldy #0

loop:
stx enemies_temp_2
cpy enemies_temp_2
beq continue
    clc 
    adc #16
    iny
    jmp loop

continue:
sta enemies_temp_1
ldy #0

;TOPLeft CORNER
lda #<(oam + (4 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (4 * 4) + 0) ;Load the hb of where we want to write
adc #0 ;Add the carry to the hb
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda enemies_y_pos,x; load our current y pos
sta (enemies_initialize_oam_adress) ,y ;Store the y position at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;Load the lower byte of where we write in oam
clc ;Clear the carry
adc #3 ;Add 3, because we now go for the x position
sta enemies_initialize_oam_adress ;Store it back

lda enemies_initialize_oam_adress + 1 ;Go to the high byte
adc #0 ;Add the carry if it got overflown

lda enemies_x_pos,x; load our current x pos
sta (enemies_initialize_oam_adress) ,y ;Store the x position at the adress IN enemies_initialize_oam_adress. Y is 0 !!
;END

;TOPRIGHT CORNER
lda #<(oam + (5 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (5 * 4) + 0) ;Load the hb of where we want to write
adc #0 ;Add the carry to the hb
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda enemies_y_pos,x; load our current y pos
sta (enemies_initialize_oam_adress) ,y ;Store the y position at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;Load the lower byte of where we write in oam
clc ;Clear the carry
adc #3 ;Add 3, because we now go for the x position
sta enemies_initialize_oam_adress ;Store it back

lda enemies_initialize_oam_adress + 1 ;Go to the high byte
adc #0 ;Add the carry if it got overflown

lda enemies_x_pos,x; load our current x pos
clc
adc enemies_additional_x_offset ;This needs a bit of an offset, because its the righter tile
sta (enemies_initialize_oam_adress) ,y ;Store the x position at the adress IN enemies_initialize_oam_adress. Y is 0 !!
;END

;BOTTOMLEFT CORNER
lda #<(oam + (6 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (6 * 4) + 0) ;Load the hb of where we want to write
adc #0 ;Add the carry to the hb
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda enemies_y_pos,x; load our current y pos
clc ;Set the carry
adc enemies_additional_y_offset ;Because our screen starts at position 10, subtract 10
sta (enemies_initialize_oam_adress) ,y ;Store the y position at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;Load the lower byte of where we write in oam
clc ;Clear the carry
adc #3 ;Add 3, because we now go for the x position
sta enemies_initialize_oam_adress ;Store it back

lda enemies_initialize_oam_adress + 1 ;Go to the high byte
adc #0 ;Add the carry if it got overflown

lda enemies_x_pos,x; load our current x pos
sta (enemies_initialize_oam_adress) ,y ;Store the x position at the adress IN enemies_initialize_oam_adress. Y is 0 !!
;END

;BOTTOMRIGHT CORNER
lda #<(oam + (7 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (7 * 4) + 0) ;Load the hb of where we want to write
adc #0 ;Add the carry to the hb
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda enemies_y_pos,x; load our current y pos
clc ;Set the carry
adc enemies_additional_y_offset ;Because our screen starts at position 10, subtract 10
sta (enemies_initialize_oam_adress) ,y ;Store the y position at the adress IN enemies_initialize_oam_adress. Y is 0 !!


lda enemies_initialize_oam_adress ;Load the lower byte of where we write in oam
clc ;Clear the carry
adc #3 ;Add 3, because we now go for the x position
sta enemies_initialize_oam_adress ;Store it back

lda enemies_initialize_oam_adress + 1 ;Go to the high byte
adc #0 ;Add the carry if it got overflown

lda enemies_x_pos,x; load our current x pos
clc
adc enemies_additional_x_offset ;This needs a bit of an offset, because its the righter tile
sta (enemies_initialize_oam_adress) ,y ;Store the x position at the adress IN enemies_initialize_oam_adress. Y is 0 !!
;END

end:
rts
.endproc

.proc move_enemy_X_position
;Move the x position of the character

lda enemies_temp ;This holds the bit to chheck which enemy is active, I need it here also
and must_enemies_reverse_walk ;Load the bits that say whether the character moves left to right or right to left
cmp enemies_temp ;Check if is the same result, if so it means i need to move the enemie from right to left
beq move_right_to_left ;Move enemies right to left
    jmp move_left_to_right ;Otherwise move left to right

move_left_to_right:
lda enemies_x_pos, X ;Load the current x position
clc ;Clear the carry
adc #ENEMY_MOVE_SPEED ;add the move speed
sta enemies_x_pos, X ;Store this position

cmp #(255 - 16) ;Check whether we are at the end of the screen (-16 because we check the top left corner)
bne end ;Is it not equall go to end
    lda must_enemies_reverse_walk ;Load the byte which holds the move direction
    eor enemies_temp ;Exor with enable byte, whis will toggle the move direction
    sta must_enemies_reverse_walk ;Store the move direction
    jmp end

move_right_to_left:
lda enemies_x_pos, X ;Load the current x position
sec ;Set the carry
sbc #ENEMY_MOVE_SPEED ;subtract the move speed
sta enemies_x_pos, X ;Store this position

cmp #0 ;Compare to 0, so check whether we are at the most left position
bne end ;If not 0, go to the end
    lda must_enemies_reverse_walk ;Load the byte which holds the move direction
    eor enemies_temp ;Exor with enable byte, whis will toggle the move direction
    sta must_enemies_reverse_walk ;Store the move direction

end:
rts
.endproc

.proc enemys_collision_character

rts
.endproc

.proc enemys_out_of_screen

rts
.endproc

.proc store_previous_scroll
;Just stores the previous scroll y position

lda scroll_y
sta enemies_old_scroll

rts
.endproc


