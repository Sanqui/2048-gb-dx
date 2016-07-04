WriteBCDByte:
    ld a, [de]
    swap a
    and $0f
    add $e8
    ld [hli], a
    ld a, [de]
    and $0f
    add $e8
    ld [hli], a
    inc de
    ret

WriteNumber:
; writes number at de to hl
    call WriteBCDByte
    call WriteBCDByte
    call WriteBCDByte
    ret
    
SprWriteNumAndCarry:
    push bc
    call Modulo10
    ld a, c
    add a
    add $60
    ld [hld], a
    pop bc
    call Div10
    ret

SprWriteNumber:
    ld a, [de]
    ld c, a
    inc de
    ld a, [de]
    ld b, a
    call SprWriteNumAndCarry
    call SprWriteNumAndCarry
    call SprWriteNumAndCarry
    call SprWriteNumAndCarry
    ret

UpdateTilemapScore:
    ; draw score
    hlcoord $11, 0
    ld a, $e0
    ld [hli], a
    inc a
    ld [hli], a
    inc a
    ld [hli], a
    hlcoord $11, $9
    ld a, $e3
    ld [hli], a
rept 4
    inc a
    ld [hli], a
endr
    
    hlcoord $11, 3
    ld de, H_SCORE
    call WriteNumber
    hlcoord $11, $e
    ld de, H_HIGHSCORE
    call WriteNumber
    ret

TilemapAddValues:
; down up left right
    dw 16, -16, -1, 1

UpdateTilemap:
    ld a, [H_ANIMDIR]
    add a
    ld hl, TilemapAddValues
    ld d, 0
    ld e, a
    add hl, de
    ld a, [hli]
    ld [H_CURTMAPADD], a
    ld a, [hl]
    ld [H_CURTMAPADD+1], a
    
    xor a
    ld [wCurRenderRow], a
    ; draw 2048 tiles
    ;ld hl, GridTilemap
    ;decoord 1, 0
    ;ld bc, 320
    ;di
    ;call CopyData
    
    call DrawEmptyBoard
    
    ld bc, $0000
    ld a, [H_ANIMATE]
    and a
    jr z, .regular
    ld de, wAnimFrames
    ld a, [H_ANIMFRAME]
    swap a
    sla a
    ld e, a
    jr .picked
.regular
    ld de, wGrid
.picked
    ld hl, wTilemap
    dec de
.loop
    inc de
    ld a, [de]
    res 7, a
    and a
    jr z, .blank
    ;inc a
    ;sla a
    ;sla a
    ;sla a
    ;sla a
    push af
    push bc
    push de
    
    ld a, [de]
    bit 7, a
    jr z, .noanim
    ; anim
    ld a, [H_ANIMSUB]
    and a
    jr z, .noanim
    ld b, a
    ld a, [H_CURTMAPADD]
    ld e, a
    ld a, [H_CURTMAPADD+1]
    ld d, a
.shiftloop
    add hl, de
    dec b
    jr nz, .shiftloop
.noanim
    pop de
    pop bc
    pop af
    
    push bc
    call DrawTile
    pop bc
    
    push af
    push bc
    push de
    ld a, [de]
    bit 7, a
    jr z, .noanim2
    ; anim
    ld a, [H_ANIMSUB]
    and a
    jr z, .noanim2
    ld b, a
    ld a, [H_CURTMAPADD]
    cpl
    ld e, a
    ld a, [H_CURTMAPADD+1]
    cpl
    ld d, a
.shiftloop2
    add hl, de
    inc hl
    dec b
    jr nz, .shiftloop2
.noanim2
    pop de
    pop bc
    pop af
    
.next
    inc b
    ld a, [H_GRIDW]
    cp b
    jr nz, .loop
    ld a, [wCurRenderRow]
    inc a
    ld [wCurRenderRow], a
    ld b, a
    ld a, [H_GRIDH]
    cp b
    jr z, .ret
    ld a, [H_GRIDW]
    sub 4
    jr nc, .noempty
    call SkipEmptyTiles
.noempty
    push bc
    ld a, [wSmallerTiles]
    and a
    jr nz, .smaller
.bigger
    ld bc, 16*3
    jr .gotskip
.smaller
    ld bc, 16*2
    inc bc
.gotskip
    add hl, bc
    pop bc
    ld b, 0
    jr .loop

.blank
    inc hl
    inc hl
    inc hl
    ld a, [wSmallerTiles]
    and a
    jr nz, .next
    inc hl
    jr .next
.ret
    ret

SkipEmptyTiles:
    cpl
    inc a
    ld b, a
    ld a, -1
.loop
    inc hl
    inc hl
    inc hl
    inc hl
    dec b
    jr nz, .loop
    ret

TileBorders:
    db 0 ; 0
    db 1, 1 ; 2
    db 2, 2, 2 ; 8
    db 3, 3, 3 ; 64
    db 4, 4, 4, 4, 4 ; 512

GetTileBorderIndex:
    push hl
    ld hl, TileBorders
    add l
    ld l, a
    jr nc, .nc
    inc h
.nc
    ld a, [hl]
    pop hl
    ret

addhlthrubc: MACRO
    ld bc, \1
    add hl, bc
ENDM

drawtilerow: MACRO
    ld [hli], a
    inc a
    ld [hli], a
    inc a
    ld [hli], a
    inc a
if \1 == 4
    ld [hli], a
    inc a
endc
if \1 == 3
    inc a
    inc hl
endc
ENDM

drawtile: MACRO
    bit 6, a
    jr nz, .growing
.nvmnotgrowing
    call GetTileBorderIndex
    sla a
    sla a
    sla a
    add $10
    drawtilerow \1
    push af
    addhlthrubc 12
    ld a, [H_CURTILE]
    sla a
    sla a
    sla a
    add $38
    drawtilerow \1
    addhlthrubc 12
    drawtilerow \1
    
    pop af
    
if \1 == 4
    addhlthrubc 12
    drawtilerow \1
    
    addhlthrubc 12 -((16*4)-4)
endc
if \1 == 3
    addhlthrubc 11 -((16*3)-4)
endc
    
    ret
.growing
    ld a, [H_ANIMSUB]
    and a
    jr z, .zero
    dec a
    jr z, .one
    dec a
    jr z, .two
    dec a
    jr z, .three
    jr .nvmnotgrowing
.zero
.one
    addhlthrubc 16 + 1
    lda [hli], $18
    lda [hli], $1b
    addhlthrubc 16 - 2
    lda [hli], $1c
    lda [hli], $1f
if \1 == 4
    addhlthrubc -32 + 1
endc
if \1 == 3
    addhlthrubc -32
endc
    ret
.two
.three
    addhlthrubc 16 
    lda [hli], $18
    inc a
    ld [hli], a
if \1 == 4
    inc a
    ld [hli], a
endc
    inc a
    ld [hli], a
if \1 == 4
    addhlthrubc 16 - 4
endc
if \1 == 3
    addhlthrubc 16 - 3
endc

    lda [hli], $1c
    inc a
    ld [hli], a
if \1 == 4
    inc a
    ld [hli], a
endc
    inc a
    ld [hli], a
    addhlthrubc -32
    ret
ENDM

DrawTile:
    ld [H_CURTILE], a
    ld a, [wSmallerTiles]
    and a
    jp nz, DrawTileSmall
    ld a, [H_CURTILE]
    drawtile 4
    ret

DrawTileSmall:
    ld a, [H_CURTILE]
    drawtile 3
    ret
    
CacheEmptyBoardRow:
    ld a, [H_GRIDW]
    ld b, a
    ld hl, wEmptyRowTilemapCache
.rowloop
    xor a
    push bc
    call DrawTile
    pop bc
    dec b
    jr nz, .rowloop
    call GetSizeOfRow
    ld a, c
    ld [wEmptyRowTilemapSize], a
    ret

DrawEmptyBoard:
    ld de, wTilemap
    ld b, 0
    ld a, [H_GRIDH]
    and a
    ret z
.loop
    push af
    ld hl, wEmptyRowTilemapCache
    lda c, [wEmptyRowTilemapSize]
    call CopyData
    pop af
    dec a
    jr nz, .loop
    ret

GetSizeOfRow:
    ld a, [wSmallerTiles]
    and a
    jr nz, .smaller
.bigger
    ld bc, (4*4*4)
    ret
.smaller
    ld bc, (4*4*3)
    ret

EmptyRowTilemap:
    db $10,$11,$12,$13,$10,$11,$12,$13,$10,$11,$12,$13,$10,$11,$12,$13
    db $38,$39,$3a,$3b,$38,$39,$3a,$3b,$38,$39,$3a,$3b,$38,$39,$3a,$3b
    db $3c,$3d,$3e,$3f,$3c,$3d,$3e,$3f,$3c,$3d,$3e,$3f,$3c,$3d,$3e,$3f
    db $14,$15,$16,$17,$14,$15,$16,$17,$14,$15,$16,$17,$14,$15,$16,$17


StartScoreAnim:
    ret ; XXX todo
    ld a, %11010000
    ld [rOBP0], a
    ld de, H_PLUSSCORE
    ld hl, wAnimScoreTiles+5
    call SprWriteNumber
    ld a, $74
    ld [hl], a
    push hl
    pop de
    
    ld b, 5
    ld c, 5*8
    
    ld hl, wOAM;+$8c
.loop
    lda [hli], 144+4
    lda [hli], c
    lda [hli], [de]
    inc de
    ld0 [hli]
    ld a, c
    add 8
    ld c, a
    dec b
    jr nz, .loop
    
    lda [H_ANIMSCORE], 1
    ret
    

AnimateScore:
    ret


GetTileWidth:
    ld a, [wSmallerTiles]
    and a
    jr nz, .small
.large
    ld a, 4
    ret
.small
    ld a, 3
    ret

HeightSCY:
    db 0
    db -(136 - (32*1)) / 2
    db -(136 - (32*2)) / 2
    db -(136 - (32*3)) / 2
    db -(136 - (32*4)) / 2
    db -(136 - (24*5)) / 2

WidthSCX:
    db 0
    db -(160 - (32*1)) / 2
    db -(160 - (32*2)) / 2
    db -(160 - (32*3)) / 2
    db -(160 - (32*4)) / 2
    db -(160 - (24*5)) / 2

