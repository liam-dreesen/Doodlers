;*****************************************************************
; Functions
;*****************************************************************
.proc initialize_enemy_sprites
;Sets the tile and pallete data for all the enemy sprites

ldx #0 ;Loop dx
ldy #0 ;We will need 0 for the indirect adressing
stx enemies_temp ;Store 0 in here to reset

loop:
;TOPLeft CORNER
lda #<(oam + (8 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (8 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TILE;Load our tile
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
lda #<(oam + (9 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (9 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TILE + 1;Load our tile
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
lda #<(oam + (10 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (10 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TILE + 2;Load our tile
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
lda #<(oam + (11 * 4) + 1) ;load the lower byte of where we want to write
clc ;Clear carry
adc enemies_temp ;Add the sprite increment (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (11 * 4) + 1) ;Load the hb of where we want to write
adc #0 ;Add the overflow carry if it happened
sta enemies_initialize_oam_adress + 1 ;Store it in the higher byte of the adress

lda #ENEMY_TILE + 3;Load our tile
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

rts
.endproc

.proc spawn_enemy
;We will check a random number compared to a predefined one
;If it is the same, we will spawn an enemy and activate it

;Check first if all the enemys are above the pixel 8, so they are never on the same line.
;When an enemy is deactivated, their position is automatically higher then 8!!
ldx #0 ;loop idx

loop_check_distance:
lda enemies_y_pos, X ;Check the y position of the current enemy
cmp #16 ;Check if it is bigger then 16
bcc end ;If its not, we know we cannot spawn an enemy
    cpx #MAX_AMOUNT_ENEMIES ;Is his position is bigger then 16. Check if we went through all enemies, if not check the other ones
    beq is_correct_distance 
        inx ;Increment loop idx
        jmp loop_check_distance ;Check the next enemy

is_correct_distance:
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
sta enemies_in_scene_last
eor enemies_temp ;We AND it with the shifted but in our temp
sta enemies_in_scene ;We store it back into the byte
jsr reset_enemy

end:
rts
.endproc

.proc reset_enemy
;Sets the enemies position back to 0, rely's on the fact that y holds the idx of the enemy and enemies_temp holds the anble bit

;Set the enemy position
jsr create_random_number ;Get a random number
lda random_number_lb ;load the lb
cmp #239 ;Check if the random number we got is bigger thhen 200
bcc store_positions ;If it was smaller continue
    SEC ;Clear carry
    sbc #16 ;Subctract 80, just so that the spawn more left then right

store_positions:
sta enemies_x_pos, y ;Store the random number in X
lda #0  ;Load 0
sta enemies_y_pos, y ;Set enemy y pos on 0
;End

;Set it so the character moves from left to right
lda enemies_temp ;load the able byte
and must_enemies_reverse_walk ;Check if the character we want to enable, his direction is from right to left
cmp enemies_temp ;Check if its equal
bne end ;If it is NOT equall it is already 0 so end
    lda must_enemies_reverse_walk ;If it is 1 we must disable that bit so load the direction byte
    eor enemies_temp ;eor with our enable byte which will make the direction byte 0
    sta must_enemies_reverse_walk ;Store it back
    tya ;Transfer the data which holds the enemy we will flip in x
    tax
    jsr horiontal_flip_enemy

end:
rts
.endproc

.proc enemy_update
;Goes over all the update functions, the name speaks for itself
jsr update_jitter
jsr enemys_move
jsr enemys_collision_character
jsr update_enemies_particles

rts
.endproc

.proc update_jitter
;Updates a counter so enemies dont jitter every frame

lda enemy_jitter_frame_count ;Load the frame counter
cmp #JITTER_FRAME_COUNT ;Compare if we are at the correct frame
beq reset ;If we are at the count, reset
    inc enemy_jitter_frame_count ;Else increment
    jmp end ;End

reset:
lda #0 ;Load 0 in the counter
sta enemy_jitter_frame_count ;Store it

end:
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
lda #0 ;Load A
sta enemies_did_nametable_change ;Set it so that this is back 0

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
ldy enemies_did_nametable_change ;Checks if a new nametable gets chosen
cpy #1 ;Check if it changed so == 1
bne continue ;If it didnt continue
    sec
    sbc #16 ;If it did change, subtract 16. Why 16? My guess is that when the nametable changes the differences
            ;between current scroll and previous scroll will be 240, 0. So 240 gets added so the doodler will teleport a bit downwards
            ;This solves it.

continue:
sta enemies_y_pos,x ;store the y pos

jitter:
lda enemy_jitter_frame_count ;Load the jitter counter
cmp #JITTER_FRAME_COUNT ;Check whether we have reached the count
bne check_out_of_screen ;If we have not, do not update the jitter

lda enemies_y_pos,x ;load the current y pos for enemy
cmp #0 ;Check whether we are at the top
beq add_down_velocity ;If so add an down offset so we do not go out of screen
    jsr create_random_number ;If not, get a random
    lda random_number_lb ;Load the low byte
    and #%00000001 ;Check whether it is one
    cmp #%00000001 
    beq add_down_velocity ;If not 1, add a down offset
        lda enemies_y_pos,x ;Load the y pos
        sec ;Set carry
        sbc #1 ;Subtract 1
        sta enemies_y_pos,x ;Store the new pos
        jmp check_out_of_screen ;Go to out of screen
    
add_down_velocity:
lda enemies_y_pos,x ;Load the y pos
clc ;Clear the carry
adc #1 ;Add 1
sta enemies_y_pos,x ;Store it back at the enemies pos

check_out_of_screen:
cmp #239 ;Check whether you are out of the screen
bcc end ;If not, do nothing
    lda enemies_in_scene ;Else load the enabled enemies
    eor enemies_temp ;Exor it with the current checked enemies which well disable the enemy
    sta enemies_in_scene ;Store it

end:
rts
.endproc

.proc move_enemy_oam
;This puts their position in oam
lda #0
ldy #0

loop:
stx enemies_temp_2 ;Store x in enemies temp 2
cpy enemies_temp_2 ;Compare y to it
beq continue ;If they are equall set the oam data
    clc ;Clear the carry
    adc #16 ;Add 16 to get to the next enemy
    iny ;Increment y
    jmp loop ;Jump to loop

continue:
sta enemies_temp_1 ; store the enemy offset
ldy #0 ;Reset y for indirect adressing

;TOPLeft CORNER
lda #<(oam + (8 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (8 * 4) + 0) ;Load the hb of where we want to write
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
lda #<(oam + (9 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (9 * 4) + 0) ;Load the hb of where we want to write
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
lda #<(oam + (10 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (10 * 4) + 0) ;Load the hb of where we want to write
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
lda #<(oam + (11 * 4) + 0) ;load the lower byte of where we want to write
clc ;Clear the carry
adc enemies_temp_1 ;Add the next sprite amount (16, 32, ...)
sta enemies_initialize_oam_adress ;Store it in the adress's low byte

lda #>(oam + (11 * 4) + 0) ;Load the hb of where we want to write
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
    jsr horiontal_flip_enemy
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
    jsr horiontal_flip_enemy

end:
rts
.endproc

.proc enemys_collision_character
;Checks all the points of all the sprites if they are in the character

lda #<(oam + (8 * 4) + 0) ;Load the low byte of the first sprite of the enemies
sta enemies_initialize_oam_adress ;Store the lb adress
lda #>(oam + (8 * 4) + 0) ;Load the high byte of the first sprite of the enemies
sta enemies_initialize_oam_adress + 1 ;Store the hb adress

ldx #0 ;This is the loop idx of the enemies, so 0, 1, 2
lda #%00000001 ;The bit we will use to check whether the enemy's enabled
sta temp_zp_byte0 ;Store it in the temporary

loop_x:
ldy #0 ;This is the sprite of an enemy, so 0, 1, 2, 3

cpx #(MAX_AMOUNT_ENEMIES + 1) ;Check did we go over all the enemies
beq jump_to_end ;If so jump to end (branching not possible to far away)
    inx ;Increment x
    jmp loop_y ;Do the y loop

jump_to_end:
    jmp end

loop_y:
cpy #4 ;4 Sprites per enemy, check if we went over all the sprites
beq loop_x ;If so conitnue the enemy loop
    tya ;If not, push the y idx to stack
    pha

    ;I need the y for indirect adressing with y, what happens is I go to the adress IN enemies_initialize_oam_adress.
    ;Y gets added to the adress found IN enemies_initialize_oam_adress
    ;We find here the x, y position of the sprite
    ldy #0 ;Check the first byte of the sprite so the y position
    lda (enemies_initialize_oam_adress), y
    sta enemies_temp_1 ;Store the y position
    ldy #3 ;Check the fourth byte of the sprite so the x position
    lda (enemies_initialize_oam_adress), y
    sta enemies_temp_2 ;Store the x position

    pla ;retreive the y idx
    tay

    ;Based on the sprite in this order: topleft -> topright -> bottomleft -> bottomright, we check if one of the points are in bounds
    ;These will give the sprites top left point, but for example for the top right one. We want the top right point. Thats why I add
    ;an extra offset here.
    ;Also an extra offset gets added everywhere to give some wiggle room with empty pixels
top_left_offset: ;IMMA EXPLAIN 1 OK CUZ ITS EXACTLY THE SAME FOR ANOTHER SPRITE, WHICH SPRITE??? LOOK AT THE LABEL NAME!!
    cmp #0 ;Check if the y loop idx is the same as the idx for this sprite
    bne top_right_offset ;If not do not add this offset and check the next one
        lda enemies_temp_1 ;Load the y positiom
        clc ;Clear carry
        adc #2 ;Add 2, to give the player some more wiggle room when being close to an enemy
        sta enemies_temp_1 ;Store the y position

        lda enemies_temp_2 ;Load the x positiom
        clc ;Clear carry
        adc #3 ;Add 2, to give the player some more wiggle room when being close to an enemy
        sta enemies_temp_2 ;Store the y position

top_right_offset: ;LOOK AT top_left_offset
    cmp #1
    bne bottom_left_offset
        lda enemies_temp_1
        clc
        adc #2
        sta enemies_temp_1

        lda enemies_temp_2
        clc
        adc #5
        sta enemies_temp_2

bottom_left_offset: ;LOOK AT top_left_offset
    cmp #2
    bne bottom_right_offset
        lda enemies_temp_1
        clc
        adc #6
        sta enemies_temp_1

        lda enemies_temp_2
        clc
        adc #3
        sta enemies_temp_2

bottom_right_offset: ;LOOK AT top_left_offset
    cmp #3
    bne check_collision
        lda enemies_temp_1
        clc
        adc #6
        sta enemies_temp_1

        lda enemies_temp_2
        clc
        adc #5
        sta enemies_temp_2
    ;End adding the offset.

check_collision:
tya ;Transfer my y loop idx to A
pha ;Push
txa ;Transfer my x loop idx to A
pha ;Push

ldx #0 ;Load a new x idx
ldy #0 ;Keeps track of the first sprite of the players, offset
jmp player_loop ;Do the playere loop where we check for collisions for the current character.

next_player_loop:
inx ;Increment which player we loop
cpx #2 ;Check if we went over all the players
beq continue
    tya ;Transfer the sprite offset to A
    clc ;Clear carry
    adc #16 ;Add 16 to get the 2nd player first sprite
    tay ;Transfer a to y
    jmp player_loop ;Continue the player loop

player_loop:
    ;Checks whether the point is in the bounds of the player
    ;Ill explain in c++ terms to make it easier.
    lda oam + (0 * 4) + 0, y ;Load the top position of the 16x16 player sprite
    cmp enemies_temp_1 ;compare it to the y position of the enemy sprite
    bcs next_player_loop ;if(enemy_Y_pos > character_top){ continue check; } else{ go_to_next_loop(); }
        lda oam + (0 * 4) + 3, y ;Load the left position of the 16x16 player sprite
        cmp enemies_temp_2 ;compare it to the x position of the enemy sprite
        bcs next_player_loop ; if(enemy_x_pos > character_left){ continue check; } else{ go_to_next_loop(); }
            lda oam + (3 * 4) + 0, y ;Load the bottom position of the 16x16 player sprite
            clc ;clear carry
            adc #8 ;Add 8 because we got the topleft point of the bottomright sprite
            cmp enemies_temp_1 ;compare it to the y position of the enemy sprite
            bcc next_player_loop ;if(enemy_y_pos < character_bottom){ continue check; } else{ go_to_next_loop(); }
                lda oam + (3 * 4) + 3, y ;Load the right position of the 16x16 player sprite
                clc ;Clear carry
                adc #8  ;Add 8 because we got the topleft point of the bottomright sprite
                cmp enemies_temp_2 ;compare it to the x position of the enemy sprite
                bcc next_player_loop ;if(enemy_x_pos < character_right){ continue check; } else{ go_to_next_loop(); }
                    lda players_y, x
                    clc ;clear carry
                    adc #8 ;Add 8 because we got the topleft point of the bottomright sprite
                    cmp enemies_temp_1 
                    bcc :+
                        sty died_player
                        jsr end_game ;If it reaches this, it means a corner point of an enemy is in the player, so end

                        pla ;Pull A, so no garbage on the stack when ending this method
                        pla ;Pull A
                        jmp end 
                    :
                        stx current_player_logic ;Store which player we are going over
                        jsr player_jump ;Let the player jump

                        pla ;Pull the x loop 
                        tax ;Transfer a to x
                        dex ;Decrement because count starts at loop idx
                        
                        jsr spawn_enemies_particles
                        lda #240
                        sta enemies_y_pos, x

                        inx
                        txa
                        pha

                        jmp next_player_loop ;Continue to next player

continue:
    pla ;Pop back from the stack
    tax ;Transfer this to X which is a loop idx
    pla ;Pop back from the stack
    tay ;Transfer this to Y which is a loop idx

    iny ;increment our sprite index

    lda enemies_initialize_oam_adress ;Load the current sprite lb address
    clc ;Clear the carry
    adc #4 ;Add 4 to get the next addres
    sta enemies_initialize_oam_adress ;Store the this new lb adress

    lda enemies_initialize_oam_adress + 1 ;Load the high byte
    adc #0 ;Add a carry if there is one
    sta enemies_initialize_oam_adress + 1 ;Store the new hb adress

    jmp loop_y ;Continue y loop

end:
rts
.endproc

.proc store_previous_scroll
;Just stores the previous scroll y position

lda scroll_y
sta enemies_old_scroll

rts
.endproc

.proc horiontal_flip_enemy
;Flips the enemy horizontally

ldy #0 ;Loop idx
sty enemies_temp_2 ;The place the increment is stored, to change which enemy gets flipped

loop:
sty enemies_temp_1 ;Store y in a temp
cpx enemies_temp_1 ;Check with x, x holds which enemy needs to get flipped
beq flip_enemy ;Is y and x the same. Flip that enemy
    iny ;If not, increment our loop idx
    lda enemies_temp_2 ;Load the temp which holds the increment to change which enemy we will flip
    clc ;Clear carry
    adc #16 ;Add 16 to go to next enemy
    sta enemies_temp_2 ;store it back
    jmp loop ;Loop

flip_enemy:
txa ;Transfer x to a
pha ;Push x, this is important because where this function is called, x is still needed

lda #<(oam + (8 * 4) + 0) ;Load the low byte of the first sprite of the enemies
clc ;Clear carry
adc enemies_temp_2 ;Add the offset of the enemy
sta oam_sprites_horizontal_flip_adress ;Store the lb adress

lda #>(oam + (8 * 4) + 0) ;Load the high byte of the first sprite of the enemies
adc #0 ;Add the carry
sta oam_sprites_horizontal_flip_adress + 1 ;Store the hb adress

jsr horizontal_flip_4_sprite ;Flip the sprite

pla ;Get back out x
tax ;Transfer a to x

end:
rts
.endproc

.proc horizontal_flip_4_sprite
;Important is that you put the first sprites oam adress in oam_sprites_horizontal_flip_adress.
;This will horizontally flip the 2x2 sprites
;Also important the sprites must be: topleft, topright, bottomleft, bottomright
;So the first loop you flip the topleft and topright
;The 2nd loop you flip the bottomleft and bottomright

ldx #0 ;Out loop idx

loop: 
ldy #1; Will be used for indirect adressing.
lda (oam_sprites_horizontal_flip_adress), y ;Go to the tile byte of the first sprite
sta enemies_temp_2 ;Store in a temporary

ldy #5 ;Will be used for indirect adressing.
lda (oam_sprites_horizontal_flip_adress), y ;Go to the tile byte of the second sprite
ldy #1 ;Go back to the tile of our first sprite and gice the tile data of the second sprite
sta (oam_sprites_horizontal_flip_adress), y 

ldy #5; Will be used for indirect adressing.
lda enemies_temp_2 ;Load the tile data of the first sprite which we will put in the second sprite
sta (oam_sprites_horizontal_flip_adress), y 


ldy #2; Will be used for indirect adressing.
lda (oam_sprites_horizontal_flip_adress), y ;Load the pallete data of the first sprite
eor #%01000000 ;Flip horizontally
sta (oam_sprites_horizontal_flip_adress), y ;store

ldy #6; Will be used for indirect adressing.
lda (oam_sprites_horizontal_flip_adress), y ;Load the pallete data of the second sprite
eor #%01000000 ;Flip horizontally
sta (oam_sprites_horizontal_flip_adress), y ;store


cpx #1 ;Check if we did the second loop
beq end ;If we did the 2nd loop end this
    inx ;Otherwise increment our loop idx
    lda oam_sprites_horizontal_flip_adress ;Load our low byte of oam adress
    clc ;Clear carry
    adc #8 ;Add 8 to get top the bottomleft sprite
    sta oam_sprites_horizontal_flip_adress ;Store the new adress

    lda oam_sprites_horizontal_flip_adress + 1 ;Store the high byte
    adc #0 ;Add the carry
    sta oam_sprites_horizontal_flip_adress + 1 ;Store the new adress
    jmp loop ;Continue our loop

end:
rts
.endproc

.proc handle_enemy_sound
    lda enemies_in_scene_last
	eor enemies_in_scene
	beq end
		ldx #CHANNEL_NOISE
		lda enemies_in_scene
		
		lda #ENEMY_SOUND_INDEX
		jsr play_sfx
		
		lda enemies_in_scene
		sta enemies_in_scene_last
end:
    rts
.endproc

;TEMP Macros
PARTICLES_START_TILE = $08
PARTICLES_AMOUNT_OF_TILES = 4
PARTICLES_FIRST_SPRITE = 36
PARTICLES_AMOUNT = 2; 2 * 4, IMPORTANT, so if this is 2, I use 8 sprites
PARTICLES_AMOUNT_OF_SPITES_PER_GROUP = 4

.proc spawn_enemies_particles
;Activates the particles, 
;X holds the current enemy idx, IMPORTANT!!!!!!!
tya ;Transfer y to a
pha ;Push a

ldy #0 ;Load loop idx, 0
lda #%00000001 ;Load the activation mask bit
sta particles_temp ;Store in this tem, all other enemies temp are not usable.

loop_y:
cpy #PARTICLES_AMOUNT ;Check if we went over all particle groups
beq end ;If so end this
    lda particles_temp ;load the active mask
    and enemies_particles_active ;And it
    cmp particles_temp ;Compare it to our mask
    beq continue_loop ;If its the same, it means its already active so continue the loop
        lda enemies_particles_active ;Load the current active bits
        eor particles_temp ;Exor with our bit mask -> toggles the bit, since we know its off -> we activate it
        sta enemies_particles_active ;Store it back

        ;If not the same, it means its inactive so setup the particles
        jsr setup_particles_position 
        jsr setup_particles_tile 

continue_loop:
iny ;Increment our loop ids
lda particles_temp ;Get our particles active mask
asl ;Shift to the left
sta particles_temp ;Store our particles active masj
jmp loop_y ;Continue our loop

end:
pla ;Pull a
tay ;Transfer a to y

rts
.endproc

.proc setup_particles_position
;Setup the start position for the particles
;X should hold the current enemy
;Y should hold the current particles group

lda enemies_y_pos, x ;Takes the enemies y pos
clc ;Clear carry
adc #8 ;Add 8 to get to the middle of the 2x2
sta particles_start_pos_y, y ;Store the enemies y pos into the particles

lda enemies_x_pos, x ;Takes the enemies x pos
clc ;Clear carry
adc #8 ;Add 8 to get to the middle of the 2x2
sta particles_start_pos_x, y ;Store the enemies x pos into the particles

lda #0 ;Load 0
sta particles_y_offset, y ;Store the start offset into the partciles group
sta particles_x_offset, y ;Store the start offset into the partciles group

rts
.endproc

.proc setup_particles_tile
;Loads the first tile idx
;Y should hold the current particles group

lda #PARTICLES_START_TILE ;Load the first tile
sta particles_current_tile, y ;Store the tile in the correct group

rts
.endproc

.proc particles_store_oam:
;Stores the position and tile data into oam for the sprites

ldy #0 ;Load loop idx of the particle gorup, 0

loop_y:
cpy #PARTICLES_AMOUNT ;Check if we went over all particle groups
bne end ;If so end this
    ldx #0 ;Load loop idx of the current particle, 0
    jmp loop_x ;Do the particle loop

loop_x
cpx #PARTICLES_AMOUNT_OF_SPITES_PER_GROUP
beq loop_x
    

end:
rts
.endproc

.proc update_enemies_particles
;Updates the particles oam data

jsr particles_store_oam

rts
.endproc