;*****************************************************************
; Functions
;*****************************************************************

; put your functions here: .proc and .endproc; jump to with: jmp name_func

.proc reset_nametables

;What needs to be here:
; loop checking every platform in platform_array_nametable
; if active bit set -> draw it by doing:
; address ($2000 + 32 * platform_index) -> address of the active row
; get first five bytes of the platform in (platform_array_nametable + platform_index) (this is the current plaform for the row)
; so you get XXXXXTTA -> 000XXXXX in a register
; idea 1: if we use 30 tiles per nametable then (240/30 = 8) meaning if we add 000XXXXX to active_row_address
; we can directly write to the right position in the nametable

rts
.endproc