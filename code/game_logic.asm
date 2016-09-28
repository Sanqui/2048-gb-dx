Powers:
    ;dw 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048
    dw $0001, $0002, $0004, $0008, $0016, $0032
    dw $0064, $0128, $0256, $0512, $1024, $2048
    dw $4096, $8192

AddScore:
    push hl
    push de
    ld hl, Powers
    ld e, a
    ld d, 0
    add hl, de
    add hl, de
    ld a, [hli]
    ld h, [hl]
    ld l, a
    ld [H_PLUSSCORE+1], a
    ld a, h
    ld [H_PLUSSCORE], a
    push hl
    pop de
    ld hl, H_SCORE+2
    ld a, [hl]
    add e
    daa
    ld [hld], a
    ld a, [hl]
    adc d
    daa
    ld [hld], a
    jr nc, .nc
    inc [hl]
.nc
    
    ld hl, H_SCORE
    ld de, H_HIGHSCORE
    ld a, [de]
    cp [hl]
    jr z, .maybe1
    jr nc, .nothi
    jr c, .new
.maybe1
    inc de
    inc hl
    ld a, [de]
    cp [hl]
    jr z, .maybe2
    jr nc, .nothi
    jr c, .new
.maybe2
    inc de
    inc hl
    ld a, [de]
    cp [hl]
    jr z, .nothi
    jr nc, .nothi
    jr c, .new
    
.new
    ld de, H_HIGHSCORE+2
    ld hl, H_SCORE+2
    lda [de], [hld]
    dec de
    lda [de], [hld]
    dec de
    lda [de], [hl]
    
    call WriteHighScoreToSRAM
    
.nothi
    pop de
    pop hl
    ret



Has2048Tile:
    ld a, [H_CONTINUING]
    and a
    ret nz
    ld hl, wGrid
    lda b, [wGridSize]
.loop
    ld a, [hli]
    cp 11
    ret z
    dec b
    jr nz, .loop
    ld a, 1
    and a
    ret

ClearMergeBits:
    ; operates on hl
    lda b, [wGridSize]
.loop
    res 7, [hl]
    inc hl
    dec b
    jr nz, .loop
    ret

PushAnimFrame:
    push de
    ld hl, wAnimFrame
    ld de, wAnimFrames
    ld a, [H_CURANIMFRAME]
    inc a
    ld [H_CURANIMFRAME], a
    dec a
    swap a
    sla a
    ld e, a
    ld b, 0
    lda c, [wGridSize]
    call CopyData
    
    ld hl, wGrid
    ld de, wAnimFrame
    ld b, 0
    lda c, [wGridSize]
    call CopyData
    
    ld hl, wAnimFrame
    call ClearMergeBits
    pop de
    ret
    

;AddValues:
;; down up left right
;    db 4, -4, -1, 1
GetAddValue:
    ld a, [H_CURDIR]
    and a
    jr z, .down
    dec a
    jr z, .up
    dec a
    jr z, .left
.right
    ld a, 1
    ret
.down
    ld a, [H_GRIDW]
    ret
.up
    ld a, [H_GRIDW]
    cpl
    inc a
    ret
.left
    ld a, -1
    ret


;NextValues:
;    db 1, 1, 4, 4
GetNextValue:
    ld a, [H_CURDIR]
    and a
    jr z, .down
    dec a
    jr z, .up
.left
.right
    ld a, [H_GRIDW]
    ret
.down
.up
    ld a, 1
    ret

;BeginValues:
;; down up left right
;    db 8, 4, 1, 2
GetBeginValue:
    ld a, [H_CURDIR]
    and a
    jr z, .down
    dec a
    jr z, .up
    dec a
    jr z, .left
.right
    ld a, [H_GRIDW]
    dec a
    dec a
    ret
.down
    ld a, [H_GRIDW]
    ld b, a
    ld a, [wGridSize]
    sub b
    sub b
    ret
.up
    ld a, [H_GRIDW]
    ret
.left
    ld a, 1
    ret

SetGridSize:
    ld a, [H_GRIDW]
    ld b, a
    ld a, [H_GRIDH]
    ld c, a
    xor a
.loop
    add c
    dec b
    jr nz, .loop
    
    ld [wGridSize], a
    
    xor a
    ld [wSmallerTiles], a
    
    ld a, [H_GRIDW]
    cp 5
    jr nc, .bigger
    ld a, [H_GRIDH]
    cp 5
    jr nc, .bigger
    ret
.bigger
    lda [wSmallerTiles], 1
    ret

SetCurSizes:
    ld a, [H_CURDIR]
    and a
    jr z, .down
    dec a
    jr z, .up
.left
.right
    lda [wCurPrimarySize], [H_GRIDW]
    lda [wCurSecondarySize], [H_GRIDH]
    ret
.down
.up
    lda [wCurPrimarySize], [H_GRIDH]
    lda [wCurSecondarySize], [H_GRIDW]
    ret

PrepareDirVals:
    call GetAddValue
    ld [H_CURADD], a
    
    call GetNextValue
    ld [H_CURNEXT], a
    
    call SetCurSizes
    
    lda b, [wCurPrimarySize]
    lda c, [H_CURADD]
    dec b
    dec b
    xor a
.loop
    add c
    dec b
    jr nz, .loop
    ld [wCurReverseAdd], a
    
    ret

movestep: MACRO
.outerloop
    call GetBeginValue
    
    ld hl, wGrid
    add l
    ld l, a
    
    ld c, 1
    xor a
    ld [H_CURSECONDARY], a
    ld e, 0 ; change occured
    
.loopx
    ld a, [hl] ; this tile
    and a
    jr z, .donex
    ld b, a
    ld a, [H_CURADD]
    add l
    ld l, a
    ld a, [hl] ; target tile
    and a
    jr z, .empty ; target is empty
    cp b
    jr z, .same ; target is same - merge them
    bit BIT_TILE_NEG, a
    jr nz, .div_into ; target is a div tile
    bit BIT_TILE_NEG, b
    jr nz, .div_from ; source is a div tile
.nothing
    ; nothing to do here
    ld a, [H_CURADD]
    ld d, a
    ld a, l
    sub d
    ld l, a
.donex
    inc c
    ld a, [wCurPrimarySize]
    cp c
    jr z, .next
    
    ld a, [H_CURADD]
    ld d, a
    ld a, l
    sub d
    ld l, a
    jr .loopx
    
.next
    ld c, 1
    ld a, [H_CURSECONDARY]
    inc a
    ld [H_CURSECONDARY], a
    ld d, a
    ld a, [wCurSecondarySize]
    cp d
    jr z, .donestep
    ;inc c
    ld a, [wCurReverseAdd]
    ld d, a
    ld a, l
    add d
    ld l, a
    ld a, [H_CURNEXT]
    add l
    ld l, a
    jr .loopx
ENDM    

EmptySourceTile:
    ld a, [H_CURADD]
    ld d, a
    ld a, l
    sub d
    ld l, a
    xor a
    ld [hl], a
    set 7, l
    set 7, [hl]
    res 7, l
    ld e, 1
    ret

MoveGrid:
; a = direction
    ld [H_CURDIR], a
    
    call CanMoveGridDir
    ret z
    
    ld a, [wUndoEnabled]
    and a
    jr z, .noundo
    
    lda [wUndoPossible], 1
    
    ld hl, wGrid
    ld de, wUndoGrid
    lda c, [wGridSize]
    ld b, 0
    call CopyData
    
    lda [wLastScore], [H_SCORE]
    lda [wLastScore+1], [H_SCORE+1]
    lda [wLastScore+2], [H_SCORE+2]
    
.noundo
    
    call PushAnimFrame
    ;xor a
    ;ld [H_CURANIMFRAME], a
    ; moved after animation ends
    ld [H_PLUSSCORE], a
    ld [H_PLUSSCORE+1], a
    
    call PrepareDirVals
    
    movestep
    
.empty
    ld [hl], b
    call EmptySourceTile
    jr .donex
.same
    bit 7, [hl]
    jr nz, .nothing
    inc [hl]
    ld a, [hl]
    set 7, [hl]
    bit BIT_TILE_NEG, a
    call z, AddScore ; don't add score when merging negative tiles
.noscore
    call EmptySourceTile
    jr .donex
.div_from
    bit 7, [hl]
    jr nz, .nothing
    bit BIT_TILE_NEG, a
    jr nz, .nothing ; don't divide negative tiles
    res BIT_TILE_NEG, b
    sub b
    jr z, .zero ; of .div_into
    jr nc, .notneg ; .of div_into
    jr .neg
.div_into
    bit 7, [hl]
    jr nz, .nothing
    bit BIT_TILE_NEG, b
    jr nz, .nothing ; don't divide negative tiles
    res BIT_TILE_NEG, a
    cpl
    inc a
    add b
    jr z, .zero ; if resulting tile is empty, don't set the merging bit
    ; that would prevent tiles from going onto that position 
    jr c, .notneg
.neg
    cpl
    inc a
    set BIT_TILE_NEG, a
.notneg
    set BIT_TILE_MERGING, a
.zero
    ld [hl], a
    call EmptySourceTile
    jp .donex
.donestep
    call PushAnimFrame
    ld a, e
    and a
    jr z, .donemoving
    ld e, 0
    jp .outerloop
.donemoving
    ; setup animation
    ld a, [H_CURDIR]
    ld [H_ANIMDIR], a
    
    lda [wAnimCanBeSkipped], 1
    call SetUpAnimation
    
    ; etc
    ld hl, wGrid
    call ClearMergeBits
    ;call UpdateTilemapScore ; do this after an animation
    ld a, [wRhythmMode]
    and a
    jr nz, .nonewtile
    
    ld a, [wNumTilesAdded]
    and a
.addtileloop
    jr z, .newtilesadded
    push af
    call AddNewTile
    pop af
    dec a
    jr .addtileloop
.newtilesadded
    call PushAnimFrame
.nonewtile
    
    call DelayFrame ; sorta avoid redraw failures?
    
    call CanMoveGrid
    call z, GameOver
    call Has2048Tile
    call z, YouWin
    xor a ; else we'll hit other directional keys
    ret

CanMoveGridDir:
; a = direction
    ld [H_CURDIR], a
    
    call PrepareDirVals
    
    movestep
.empty
.same
.div_into
.div_from
    ld a, 1
    and a
    ret
.donestep
    ; we didn't find any move
    xor a
    ret

CanMoveGrid:
    ld a, 0
    call CanMoveGridDir
    ret nz
    ld a, 1
    call CanMoveGridDir
    ret nz
    ld a, 2
    call CanMoveGridDir
    ret nz
    ld a, 3
    call CanMoveGridDir
    ret

MoveDown:
    ld a, 0
    jp MoveGrid
MoveUp:
    ld a, 1
    jp MoveGrid
MoveLeft:
    ld a, 2
    jp MoveGrid
MoveRight:
    ld a, 3
    jp MoveGrid

AddNewTile:
    ; pick tile (2=90, 4=10%)
    call GetRNG
    cp 256/10
    jr c, .four
    ld d, 1
    jr .picked
.four
    ld d, 2
.picked

    ; find free tiles
    lda b, [wGridSize]
    ld c, 0 ; amount of free tiles
    ld hl, wGrid
.loop
    ld a, [hli]
    and a
    jr nz, .nonfree
    inc c
.nonfree
    dec b
    jr z, .counted
    jr .loop
.counted
    ld a, c
    and a
    ret z ; no free tiles
    
    call GetRNG
    call ModuloC
    inc a
    ld b, a
    
    ld hl, wGrid
.loop2
    ld a, [hli]
    and a
    jr nz, .loop2
    dec b
    jr nz, .loop2
    dec hl
    ld [hl], d
    
    set 7, l
    set 6, [hl]
    res 7, l
    
    ld a, 1
    and a ; unset z
    ret


InitGame:
    call SetGridSize
    
    call ZeroOutTimer
    
    call CacheEmptyBoardRow
    
    ld a, [H_GRIDH]
    ld c, a
    ld b, 0
    ld hl, HeightSCY
    add hl, bc
    ld a, [hl]
    ld [wSCY], a
    
    ld a, [H_GRIDW]
    ld c, a
    ld b, 0
    ld hl, WidthSCX
    add hl, bc
    ld a, [hl]
    ld [wSCX], a
    
    lda [wSCY2], 0
    lda [wSCX2], 0
    ld a, $8*$11 - 1
    call SetUpStatInterrupt
    xor a
    ld [H_SCORE], a
    ld [H_SCORE+1], a
    ld [H_SCORE+2], a
    ld [H_GAMEOVER], a
    ld [wGameOverTimeout], a
    ;ld hl, wGrid
    ;ld b, 16
    ;call FillMemory
    call ClearOAM
    
    ld a, [wRhythmMode]
    and a
    jr nz, .onestartingtile
    call AddNewTile
.onestartingtile
    call AddNewTile
    call PushAnimFrame
    xor a
    ld [wAnimCanBeSkipped], a
    call SetUpAnimation
    ;xor a
    ;ld [H_ANIMATE], a
    ;ld [H_ANIMDIR], a
    call UpdateTilemap
    call UpdateTilemapScore
    lda [H_FAST_VCOPY], 1
    ;ld a, 1
    ;ld [wGrid+5], a
    ;ld [wGrid+10], a
    
    ;ld a, %11100100
    ;ld [rBGP], a
    
    
    copy wTargetBGPal, DefaultBGPal
    ld de, wTargetBGPal
    call GenHuePalette
    copy wTargetOAMPal, DefaultOAMPal
    
    call FadeFromWhite
    ;hlcoord 0, 1
    ;ld a, $04
    ;ld b, $0e
    ;call WriteDataInc
    
.gameloop
    frame
    
    ld a, [wRhythmMode]
    and a
    call nz, HandleRhythm
    
    ld a, [H_ANIMATE]
    and a
    jr z, .input
    ; animate
    
    ld a, [wAnimFinalFrame]
    and a
    jr nz, .finishanim
    
    ld a, [H_GAMEOVER]
    and a
    jr nz, .forceanim
    ld a, [wAnimCanBeSkipped]
    and a
    jr z, .forceanim
    ld hl, H_JOYNEW
    ld a, [hl]
    ;ld [hl], 0
    swap a
    and %00001111
    and a
    jr nz, .skipanim
.forceanim
    
    lda [H_FAST_VCOPY], 1

    call UpdateTilemap
    
    call GetTileWidth
    ld b, a
    
    ld a, [wAnimBurstMode]
    and a
    jr z, .notburst
    ld a, [H_ANIMSUB]
    inc a
    ld [H_ANIMSUB], a
    cp b
    jr z, .animsubdone
.notburst
    call AdvanceAnimSubValue
    jr nz, .gameloop
.animsubdone
    
    ld a, [wAnimReverse]
    and a
    jr nz, .reverse
    ld [H_ANIMSUB], a
    jr .gotanimsub
.reverse
    call GetTileWidth
    ld [H_ANIMSUB], a
.gotanimsub
    
    call AdvanceAnimFrameValue
    
    jr .gameloop
.finishanim
    xor a
    ld [wAnimBurstMode], a
    jr .doneanim
.skipanim
    lda [wAnimBurstMode], 1
.doneanim
    lda [wLastAnimFrames], [H_CURANIMFRAME]
    xor a
    ld [H_ANIMATE], a
    ld [H_CURANIMFRAME], a
    call UpdateTilemap
    call UpdateTilemapScore
    call StartScoreAnim
    ;jr .gameloop
    lda [H_FAST_VCOPY], 1
.input
    call AnimateScore
    ld a, [H_GAMEOVER]
    and a
    jr nz, .gameover
    ld hl, H_JOYNEW
    ld a, [hl]
    ld [hl], 0
    
    bit B_, a
    jr z, .notundo
    call Undo
    jr .undid
.notundo
    
    swap a
; down up left right
    bit 3, a
    call nz, MoveDown
    bit 2, a
    call nz, MoveUp
    bit 1, a
    call nz, MoveLeft
    bit 0, a
    call nz, MoveRight
.undid
    
    ld a, [H_ANIMATE]
    and a
    jp nz, .gameloop
    xor a
    ld [wAnimBurstMode], a
    jp .gameloop
.gameover
    ld a, [wGameOverTimeout]
    dec a
    ld [wGameOverTimeout], a
    call ScrollGameOverText
    ld a, [wGameOverTimeout]
    cp 40
    call z, HalfGameOverTimeout
    ld a, [wGameOverTimeout]
    cp 40
    jr nc, .dontfade
    and %00000111
    and a
    call z, StepFadeBG
.dontfade
    ld a, [wGameOverTimeout]
    and a
    jp nz, .gameloop
    ld a, [H_GAMEOVER]
    cp 1
    call z, GameOverScreen
    ld a, [H_GAMEOVER]
    cp 2
    call z, YouWinScreen
    call UpdateTilemap
    call UpdateTilemapScore
    lda [H_FAST_VCOPY], 1
.goloop
    frame
    ld a, [H_JOYNEW]
    and a, %00000100
    jr nz, .select
    ld a, [H_JOYNEW]
    and a, %00001001 ; A or START
    jr z, .goloop
    call FateToWhite_
    jp InitGame
.select
    ld a, [H_GAMEOVER]
    cp 2
    jr nz, .goloop
    xor a
    ld [H_GAMEOVER], a
    ld a, 1
    ld [H_CONTINUING], a
    call ClearOAM
    ld a, %11100100
    ld [rBGP], a
    jp .gameloop

Undo:
    ld a, [wRhythmMode]
    and a
    jr z, .notrhythm
    ld b, b ; undo in rhythm mode: shouldn't happen
    ret
.notrhythm
    ld a, [wUndoEnabled]
    and a
    ret z
    ld a, [wUndoPossible]
    and a
    ret z
    
    xor a
    ld [wUndoPossible], a
    
    lda [H_SCORE], [wLastScore]
    lda [H_SCORE+1], [wLastScore+1]
    lda [H_SCORE+2], [wLastScore+2]
    
    ld hl, wUndoGrid
    ld de, wGrid
    lda c, [wGridSize]
    lda b, 0
    call CopyData
    
    ld hl, wUndoGrid
    ld de, wAnimFrame
    lda c, [wGridSize]
    lda b, 0
    call CopyData
    
    xor a
    ld [H_ANIMATE], a
    call SetUpAnimation
    lda [wAnimReverse], 1
    ld [wAnimCanBeSkipped], a
    ld a, [wLastAnimFrames]
    dec a
    ld [H_ANIMFRAME], a
    ;ld a, [H_ANIMDIR]
    ;xor %01
    ;ld [H_ANIMDIR], a
    call GetTileWidth
    ld [H_ANIMSUB], a
    xor a
    ld [wAnimBurstMode], a
    ld [wAnimCanBeSkipped], a
    ret

AdvanceAnimSubValue:
    ld a, [wAnimReverse]
    and a
    jr nz, .reverse
    ld a, [H_ANIMSUB]
    inc a
    ld [H_ANIMSUB], a
    cp b
    ret
.reverse
    ld a, [H_ANIMSUB]
    dec a
    ld [H_ANIMSUB], a
    cp $ff
    ret
    

AdvanceAnimFrameValue:
    ld a, [wAnimReverse]
    and a
    ld a, [H_ANIMFRAME]
    jr nz, .reverse
.forwards
    inc a
    ld [H_ANIMFRAME], a
    ld b, a
    ld a, [H_CURANIMFRAME]
    cp b
    ret nz
    lda [wAnimFinalFrame], 1
    ret
.reverse
    dec a
    ld [H_ANIMFRAME], a
    and a
    ret nz
    lda [wAnimFinalFrame], 1
    ret

HandleRhythm:
    ld a, [wCurRhythmFrames]
    dec a
    ld [wCurRhythmFrames], a
    ret nz
    
    ld a, [wRhythmFrames]
    ld [wCurRhythmFrames], a
    call AddNewTile
    jr z, .nospace
    call PushAnimFrame
    call SetUpAnimation
    
    xor a
    ld [wUndoPossible], a
    
    ret
.nospace
    ld a, [wPanic]
    inc a
    ld [wPanic], a
    ret

SetUpAnimation:
    ld a, [H_ANIMATE]
    and a
    ret nz
    ld a, 1
    ld [H_ANIMATE], a
    ld [H_FAST_VCOPY], a
    ld a, 1
    ld [H_ANIMSUB], a
    xor a
    ld [H_ANIMFRAME], a
    ld [wAnimFinalFrame], a
    ld [wAnimReverse], a
    ret

ZeroOutTimer:
    xor a
    ld hl, wFrames
    ld [hli], a
    ld [hli], a
    ld [hli], a
    ld [hl], a
    ret
