InitTitle:
    ; set up ingame graphics
    ld hl, Title
    ld de, $9000
    ld bc, $800
    call CopyData
    ld hl, Title+$800
    ld de, $8800
    ld bc, $100
    call CopyData
    
    copy $8000, MenuSprites
    
    ld b, 7
    ld c, 5
    xor a
    ld d, 8*8 + 5
    ld hl, wOAM
    
.menuspriteloop
    ld e, 160/2 - (8*7)/2 + 8
    push bc
    call WriteSpriteRow
    pop bc
    push af
    ld a, $10 + 1
    add d
    ld d, a
    pop af
    inc a
    inc a
    dec c
    jr nz, .menuspriteloop
    
    lda [wMainMenuOption], 3
    call SetMenuSpriteAttributes
    
    ld a, $60
    ld b, 5
    lb de, $4*8 + 16, $e*8 + 8
    ld hl, wOAM+4*7*5
    call WriteSpriteRow
    
    ld hl, TitleTilemap
    ld de, wTilemap
    ld bc, TitleTilemapEnd-TitleTilemap
    call CopyData
    
    ld a, $8f
    ld l, e
    ld h, d
    ld bc, $14*($12-$06)
    call FillMemory16
    
    ;ld l, e
    ;ld h, d
    ld hl, $98e0
    ld bc, $20*($13-$06)
    call FillMemory16
    
    
    call CopyWholeTilemap
    
    ld hl, wBGPal
    ld bc, wOAMPalEnd-wBGPal
    ld a, $ff
    call FillMemory16
    
    call CopyPals
        
    call LoadHighScoreFromSRAM
        
    call EnableLCD
    
    xor a
    ld [$ffff], a
    ld a, %00001011
    ld [$ffff], a
    ei
    frame
    xor a
    ld [H_FIRSTVBLANK], a
    
    
    copy wTargetBGPal, DefaultBGPal
    ld de, wTargetBGPal
    call GenHuePalette
    copy wTargetOAMPal, DefaultOAMPal
    
    call SetUpBGScrolling
    call FadeFromWhite
    
    jp DoTitleScreenMenu

DoTitleScreenMenu:
    call ListenSerial
.menuloop
    frame
    ld a, [wSerialRecv]
    cp SERIAL_HANDSHAKE1
    jp z, TwoPlayersSlaveFadeIn
    ;call ScrollMainMenuBG
    ld a, [H_JOYNEW]
    bit UP, a
    jr nz, .up
    bit DOWN, a
    jr nz, .down
    bit A_, a
    jr nz, .a
    jr .menuloop
.up
    ld a, [wMainMenuOption]
    call ClearMenuSpriteAttributes
    ld a, [wMainMenuOption]
    sub 1
    jr nc, .changed
    ld a, 4
    jr .changed
.down
    ld a, [wMainMenuOption]
    call ClearMenuSpriteAttributes
    ld a, [wMainMenuOption]
    inc a
    cp $5
    jr nz, .changed
    xor a
    jr .changed
.changed
    ld [wMainMenuOption], a
    call SetMenuSpriteAttributes
    jr .menuloop
.a
    call FadeToWhite
    call DisableBGScrolling
    
    ld hl, MenuOptionsTable
    ld a, [wMainMenuOption]
    sla a
    ld c, a
    ld b, 0
    add hl, bc
    snaphl
    jp hl

mul7: MACRO
    ld b, a
    sla a
    sla a
    sla a
    sub b
ENDM

mul4: MACRO
    sla a
    sla a
ENDM

ClearMenuSpriteAttributes:
    mul7
    mul4
    ld hl, wOAM
    add l
    ld l, a
    
    ld b, 7
    xor a
    jp SetSpriteAttributes

SetMenuSpriteAttributes:
    mul7
    mul4
    ld hl, wOAM
    add l
    ld l, a
    
    ld b, 7
    ld a, $11
    jp SetSpriteAttributes

MenuOptionsTable:
    dw Continue
    dw NewGame
    dw TwoPlayers
    dw Scoreboard
    dw Options



TitleTilemap:
    db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
    db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
    db $00, $00, $0f, $01, $02, $03, $04, $05, $06, $07, $08, $09, $0a, $0b, $0c, $0d, $0e, $00, $00, $00
    db $00, $00, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $1a, $1b, $1c, $1d, $1e, $1f, $00, $00
    db $00, $00, $20, $21, $22, $23, $24, $25, $26, $27, $28, $29, $2a, $2b, $2c, $2d, $2e, $2f, $00, $00
    db $00, $00, $30, $31, $32, $33, $34, $35, $36, $37, $38, $39, $3a, $3b, $3c, $3d, $3e, $3f, $00, $00
    db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $7e, $7f, $00, $00, $00, $00, $00
TitleTilemapEnd

Continue:
.loop
    frame
    ld a, [H_JOY]
    bit UP, a
    jr nz, .up
    bit DOWN, a
    jr nz, .down
    bit A_, a
    jr nz, .end
    jr .loop
.up
    ld a, [wHue]
    dec a
    ld [wHue], a
    call SetHuePal
    jr .loop
.down
    ld a, [wHue]
    inc a
    ld [wHue], a
    call SetHuePal
    jr .loop
.end
    jp InitTitle

SetHuePal:
    ;ld a, [wHue]
    ld de, wBGPal
    call GenHuePalette
    
    lda [wVCopyBGPal], 1
    ret
    
TwoPlayersSlaveFadeIn:
    call FadeToWhite
    call DisableBGScrolling

TwoPlayersSlave:
    dbg "received 20 sending 48"
    ld a, SERIAL_HANDSHAKE2
    call PokeSerial
    xor a
    ld [wSerialRecv], a
.loop
    frame
    ld a, [wSerialRecv]
    cp SERIAL_OK
    jr nz, .loop
    xor a
    ld [wSerialMaster], a
    dbg "serial: am slave"
    jr @

TwoPlayers:
    xor a
    ld [wSerialRecv], a
.loop
    frame
    ld a, [wSerialRecv]
    cp SERIAL_HANDSHAKE1
    jr z, TwoPlayersSlave
    cp SERIAL_HANDSHAKE2
    jr z, .master
    ld a, $20
    call PokeSerial
    
    jr .loop

.master
    ld a, SERIAL_OK
    call PokeSerial
    ld a, 1
    ld [wSerialMaster], a
    dbg "serial: am master"
    jr @

Scoreboard:
Options:
    ;call FadeToWhite
    ;jp Start
    jp NewGame

NewGame:
    ;call FadeToWhite
    call DisableLCD
    
    xor a
    ld hl, $9800
    ld bc, $20*$20
    call FillMemory16
    
    call ClearTilemap
    
    ;call CopyWholeTilemap
    
    ; set up ingame graphics
    ld hl, Tiles
    ld de, $9000
    ld bc, $800
    call CopyData
    
    ld hl, Tiles+$800
    ld de, $8800
    ld bc, $800
    call CopyData
    
    ld hl, Sprites
    ld de, $8000
    ld bc, $800
    call CopyData
    
    lda [H_FAST_VCOPY], 1
    call EnableLCD
    
    ld a, [wMainMenuOption]
    inc a
    ld [H_GRIDH], a
    ld [H_GRIDW], a
    
    lda [wUndoEnabled], 1
    ld [wNumTilesAdded], a
    
    ;lda [wRhythmMode], 1
    ;lda [wRhythmFrames], $40
    ;lda [wCurRhythmFrames], $40
    
    jp InitGame

