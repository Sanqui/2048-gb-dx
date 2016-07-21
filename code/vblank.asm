CopyOneBGPal:
    ld a, $80
    ld [rBGPI], a
    ld c, rBGPD & $00ff
    ld hl, wBGPal
    ld b, 8
.loop
    ld a, [hli]
    ld [c], a
    djnz .loop
    ret


VBlankHandler:
    push af
    push bc
    push de
    push hl
    
    lda [rSCY], [wSCY]
    lda [rSCX], [wSCX]
    
    ld a, [H_FAST_VCOPY]
    and a
    jr z, .regular
    call FastVblank
    xor a
    ld [H_FAST_VCOPY], a
    jr .copied
.regular
    ; load the bottom row (contains score)
    call VblankCopyBottomRow
    ld a, [wVCopyBGPal]
    and a
    jr z, .skip
    call CopyOneBGPal
.skip
.copied
    call $FF80
    
    
    call ScrollBG
    
    call ReadJoypadRegister
    ld hl, H_TIMER
    inc [hl]
    call GetRNG
    pop hl
    pop de
    pop bc
    lda [H_PASTVBLANK], 1
    pop af
    reti

FastVblank:
    ld [wSPTmp], sp
    ld sp, wTilemap;+22
    ld hl, $9800; + $22
    ld b, 6
.loop
rept 2
    popdetohli 8
    ld de, $10
    add hl, de
    ;add sp, $4
endr
    dec b
    jr nz, .loop
; squeeze in one last row
    popdetohli 8
    ld de, $10
    add hl, de
    ;add sp, $4
;...and a bit
    popdetohli 2
; and now wait patiently for blank
    waithblank
    ; go!
    popdetohli 6
    ld de, $10
    add hl, de
    ;add sp, $4
    
    waithblank
    popdetohli 6
    
    waithblank
    popdetohli 2
    ld de, $10
    add hl, de
    ;add sp, $4
    popdetohli 4
    waithblank
    popdetohli 4
    
    ld a, [wSPTmp]
    ld l, a
    ld a, [wSPTmp+1]
    ld h, a
    ld sp, hl
    ret

VblankCopyBottomRow:
    ld hl, wTilemap+(20*17)
    ld de, $9a20
rept 19
    ld a, [hli]
    ld [de], a
    inc e
endr
    ld a, [hl]
    ld [de], a
    ret

HBlankHandler:
    push af
    push hl
    
    ld a, [rLY]
    ld l, a
    ld h, wSCYn>>8
    lda [rSCY], [hl]
    
    ld h, wSCXn>>8
    lda [rSCX], [hl]
    
    pop hl
    pop af
    reti

; a standard function:
; this function directly reads the joypad I/O register
; it reads many times in order to give the joypad a chance to stabilize
; it saves a result in [H_JOY] in the following format
; (set bit indicates pressed button)
; bit 0 - A button
; bit 1 - B button
; bit 2 - Select button
; bit 3 - Start button
; bit 4 - Right
; bit 5 - Left
; bit 6 - Up
; bit 7 - Down
ReadJoypadRegister: ; 15F
    ld a, [H_JOY]
    ld [H_JOYOLD], a
	ld a,%00100000 ; select direction keys
	ld c,$00
	ld [rJOYP],a
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	cpl ; complement the result so that a set bit indicates a pressed key
	and a,%00001111
	swap a ; put direction keys in upper nibble
	ld b,a
	ld a,%00010000 ; select button keys
	ld [rJOYP],a
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	ld a,[rJOYP]
	cpl ; complement the result so that a set bit indicates a pressed key
	and a,%00001111
	or b ; put button keys in lower nibble
	ld [$fff8],a ; save joypad state
	ld a,%00110000 ; unselect all keys
	ld [rJOYP],a
	
	ld a, [H_JOY]
	ld b, a
	ld a, [H_JOYOLD]
	xor $ff
	and b
	ld [H_JOYNEW], a
	
	ld a, [H_JOY]
	cp %00001111
	ret nz
	jp Start150
	
	ret
