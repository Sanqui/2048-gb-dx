WriteDMACodeToHRAM:
	ld c, $80
	ld b, $a
	ld hl, DMARoutine
.copyLoop
	ld a, [hli]
	ld [$ff00+c], a
	inc c
	dec b
	jr nz, .copyLoop
	ret

DMARoutine:
	ld a, wOAM >> 8
	ld [$ff00+$46], a
	ld a, $28
.loop
	dec a
	jr nz, .loop
	ret

WriteSpriteRow:
    ; a = tile id
    ; b = amount
    ; de = xy
    ; hl = target
.loop
    ld [hl], d
    inc hl
    ld [hl], e
    ld c, a
    ld a, e
    add 8
    ld e, a
    ld a, c
    inc hl
    ld [hli], a
    inc a
    inc a
    ld [hl], 0
    inc hl
    dec b
    jr nz, .loop
    ret


ScrollSpriteRow:
    ; b = amount
    ; de = xy delta
    ; hl = target
.loop
    ld a, [hl]
    add d
    ld [hli], a
    ld a, [hl]
    add e
    ld [hli], a
    
    inc hl
    inc hl
    dec b
    jr nz, .loop
    ret

SetSpriteAttributes:
.loop
    inc hl
    inc hl
    inc hl
    ld [hli], a
    djnz .loop
    ret

ClearOAM:
    xor a
    ld hl, wOAM
    ld b, 4*$28
    call FillMemory
    ret
    
