HalfGameOverTimeout:
    ld a, %10100100
    ld [rBGP], a
    ret

GameOver:
    ld a, 1
    ld [H_GAMEOVER], a
    ld a, 90
    ld [wGameOverTimeout], a
    xor a
    ld [wAnimBurstMode], a
    
    xor a
    ld b, 10
    ld de, $0034
    ld hl, wOAM
    call WriteSpriteRow
    ret

GameOverScreen:
    ld a, %10010100
    ld [rBGP], a
    ;xor a
    ;ld b, 10
    ;ld de, $4034
    ;ld hl, wOAM
    ;call WriteSpriteRow
    ld a, $30
    ld b, 6
    ld de, $6444
    ld hl, wOAM+4*10
    call WriteSpriteRow
    ret

YouWin:
    ld a, 2
    ld [H_GAMEOVER], a
    ld a, 90
    ld [wGameOverTimeout], a
    xor a
    ld [wAnimBurstMode], a
    ret
    
YouWinScreen:
    ld hl, H_GAMESBEATEN
    lda d, [hli]
    lda e, [hl]
    inc de
    lda [hld], e
    lda [hl], d
    call WriteHighScoreToSRAM
    
    ld a, %10010100
    ld [rBGP], a
    ld a, $14
    ld b, 9
    ld de, $4038
    ld hl, wOAM
    call WriteSpriteRow
    ld a, $30
    ld b, 6
    ld de, $6444
    ld hl, wOAM+4*9
    call WriteSpriteRow
    ret


ScrollGameOverText:
    ld hl, wOAM
    ld b, 10
    xor a
    ld e, a
    
    ld a, [wGameOverTimeout]
    ld d, 1
    cp 20
    jr c, .quad
    cp 35
    jr c, .half
    ld d, 1
    cp 47
    jr c, .ok
    ld d, 2
    cp 57
    jr c, .ok
    ld d, 3
    cp 60
    jr c, .ok
    ret ; not yet
.quad
    and %00000011
    ret z
.half
    and %00000001
    ret z
.ok
    call ScrollSpriteRow
    ret

