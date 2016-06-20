INCLUDE "constants.asm"
INCLUDE "wram.asm"

; rst vectors go unused
SECTION "rst00",HOME[0]
    ret

SECTION "rst08",HOME[8]
    ret

SECTION "rst10",HOME[$10]
    ret

SECTION "rst18",HOME[$18]
    ret

SECTION "rst20",HOME[$20]
    ret

SECTION "rst30",HOME[$30]
    ret

SECTION "rst38",HOME[$38]
    ld b, b
    ret

SECTION "vblank",HOME[$40]
	jp VBlankHandler
SECTION "lcdc",HOME[$48]
	jp HBlankHandler
SECTION "timer",HOME[$50]
	reti
SECTION "serial",HOME[$58]
	reti
SECTION "joypad",HOME[$60]
	reti

SECTION "bank0",HOME[$61]

SECTION "romheader",HOME[$100]
    nop
    jp Start150

Section "start",HOME[$150]

Start150:
    jp Start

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

CopyPals:
; currently only copies four, not eight
    ld a, $80
    ld [rBGPI], a
    ld c, rBGPD & $00ff
    ld hl, wBGPal
    ld b, 8*4
.loop
    ld a, [hli]
    ld [c], a
    djnz .loop
    
    ld hl, wOAMPal
    
    ld a, $80
    ld [rOBPI], a
    ld c, rOBPD & $00ff
    ld b, 8*4
.loopo
    ld a, [hli]
    ld [c], a
    djnz .loopo
    ret

CopyWholeTilemap:
    ld de, wTilemap
    ld hl, $9800
    ld c, $12
.rowloop
    ld b, $14
.loop
    ld a, [de]
    inc de
    ld [hli], a
    dec b
    jr nz, .loop
    dec c
    jr z, .end
    ld a, l
    add $20-$14
    ld l, a
    jr nc, .rowloop
    inc h
    jr .rowloop
.end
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
    lda [rSCY], [wSCY2]
    lda [rSCX], [wSCX2]
    pop af
    reti

DisableLCD: ; $0061
	xor a
	ld [$ff0f],a
	ld a,[$ffff]
	ld b,a
	res 0,a
	ld [$ffff],a
.waitVBlank
	ld a,[$ff44]
	cp a,$91
	jr nz,.waitVBlank
	ld a,[$ff40]
	and a,$7f	; res 7,a
	ld [$ff40],a
	ld a,b
	ld [$ffff],a
	ret

EnableLCD:
	ld a,[$ff40]
	set 7,a
	ld [$ff40],a
	ret

StepFadeBG:
    ld hl, wBGPal
    call FadePal
    ;push bc
    ;call CopyPals
    ;pop bc
    lda [wVCopyBGPal], 1
    ret

FadeToWhite:
    ld a, [H_GBC]
    and a
    jr z, FadeToWhiteDMG

    ld b, 32
.loop
    ld hl, wBGPal
    call FadePal
    ld hl, wOAMPal
    call FadePal
    
    frame
    push bc
    call CopyPals
    pop bc
    djnz .loop
    ret

FadePal:
    ld c, 8
FadePalC:

.colorloop
    call .IncColor
    ;dec hl
    ;dec hl
    ;call .IncColor
    
    dec c
    jr nz, .colorloop
    ret
    
.IncColor
    ld a, [hl]
    and %00011111
    cp $1f
    jr z, .next1
    inc a
.next1
    ld e, a
    ld a, [hli]
    and %11100000
    swap a
    srl a
    ld d, a
    ld a, [hl]
    and %00000011
    swap a
    sra a
    or d
    cp $1f
    jr z, .next2
    inc a
.next2
    ld d, a
    and %00000111
    swap a
    sla a
    or e
    dec hl
    ld [hli], a
    ld a, [hl]
    and %01111100
    srl a
    srl a
    cp $1f
    jr z, .next3
    inc a
.next3
    sla a
    sla a
    ld e, a
    ld a, d
    and %00011000
    srl a
    srl a
    srl a
    or e
    ld [hli], a
    ret
    
    

FadeToWhiteDMG:
    lda [rBGP], %11100100
    call Delay8Frames
FateToWhite_:
    lda [rBGP], %10100100
    call Delay8Frames
    lda [rBGP], %01010100
    call Delay8Frames
    lda [rBGP], %00000000
    jp Delay8Frames


FadeFromWhite:
    ld a, [H_GBC]
    and a
    jp z, FadeFromWhiteDMG

    ld b, 32
.loop
    ld hl, wBGPal
    ld de, wTargetBGPal
    call .FadePal
    ld hl, wOAMPal
    ld de, wTargetOAMPal
    call .FadePal
    
    frame
    push bc
    call CopyPals
    pop bc
    djnz .loop
    ret

.FadePal
    ld c, 8

.colorloop
    call .GetCurTargetColor
    push de
    call .DecColor
    ;dec hl
    ;dec hl
    ;call .DecColor
    pop de
    
    
    dec c
    jr nz, .colorloop
    ret

.GetCurTargetColor
    ld a, [de]
    and %00011111
    ld [wTargetR], a
    ld a, [de]
    inc de
    and %11100000
    swap a
    srl a
    ld [wTargetG], a
    ld a, [de]
    and %00000011
    swap a
    sra a
    push hl
    ld hl, wTargetG
    or [hl]
    ld [hl], a
    pop hl
    ld a, [de]
    inc de
    and %01111100
    srl a
    srl a
    ld [wTargetB], a
    ret
    
    

.DecColor
    ld a, [hl]
    and %00011111
    
    push hl
    ld hl, wTargetR
    cp [hl]
    pop hl
    
    jr z, .next1
    dec a
.next1
    ld e, a
    ld a, [hli]
    and %11100000
    swap a
    srl a
    ld d, a
    ld a, [hl]
    and %00000011
    swap a
    sra a
    or d
    
    push hl
    ld hl, wTargetG
    cp [hl]
    pop hl
    
    jr z, .next2
    dec a
.next2
    ld d, a
    and %00000111
    swap a
    sla a
    or e
    dec hl
    ld [hli], a
    ld a, [hl]
    and %01111100
    srl a
    srl a
    
    push hl
    ld hl, wTargetB
    cp [hl]
    pop hl
    
    jr z, .next3
    dec a
.next3
    sla a
    sla a
    ld e, a
    ld a, d
    and %00011000
    srl a
    srl a
    srl a
    or e
    ld [hli], a
    ret

FadeFromWhiteDMG:
    lda [rBGP], %00000000
    call Delay8Frames
    lda [rBGP], %01010100
    call Delay8Frames
    lda [rBGP], %10100100
    call Delay8Frames
    lda [rBGP], %11100100
    jp Delay8Frames

Delay8Frames:
    ld b, 4  ; i lied
    jp DelayFrames

DelayFrames:
.loop
    frame
    djnz .loop
    ret

DelayFrame:
    xor a
    ld [H_PASTVBLANK], a
.loop
    halt
    ld a, [H_PASTVBLANK]
    and a
    jr z, .loop
    ret

CopyData:
; copy bc bytes of data from hl to de
	ld a,[hli]
	ld [de],a
	inc de
	dec bc
	ld a,c
	or b
	jr nz,CopyData
	ret

CopyDataFF:
; copy data from hl to de ending with $ff (inclusive)
	ld a,[hli]
	ld [de],a
	inc de
	inc a
	ret z
	jr CopyDataFF

WriteDataInc:
; write data in hl increasing a until b.
.loop
    ld [hli], a
    inc a
    cp a, b
    jr nz, .loop
    ret

FillMemory:
; write a in hl b times
.loop
    ld [hli], a
    dec b
    jr nz, .loop
    ret
    
FillMemory16:
; write a in hl bc times
    inc b
.loop
    ld [hli], a
    dec c
    jr nz, .loop
    dec b
    jr nz, .loop
    ret

ModuloC: ; modulo c
.loop
    cp a, c
    ret c
    sub a, c
    jr .loop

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
    
ClearTilemap:
    ld hl, wTilemap
    ld bc, 20*18
.loop
    xor a
    ld [hli], a
    dec bc
    ld a, b
    or c
    jr nz, .loop
    ret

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

GetRNG:
    ld a, [rDIV]
    ld b, a
    ld a, [H_RNG1]
    xor b
    ld [H_RNG1], a
    ret

WaitForKey:
.loop
    frame
    ld a, [H_JOYNEW]
    and a, %00001001 ; A or START
    jr z, .loop
    ret

; copies DMA routine to HRAM. By GB specifications, all DMA needs to be done in HRAM (no other memory section is available during DMA)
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

; this routine is copied to HRAM and executed there on every VBlank
DMARoutine:
	ld a, wOAM >> 8
	ld [$ff00+$46], a   ; start DMA
	ld a, $28
.waitLoop               ; wait for DMA to finish
	dec a
	jr nz, .waitLoop
	ret

OpenSRAM:
	ld a, SRAM_ENABLE
	ld [MBC1SRamEnable], a
	xor a
	ld [MBC1SRamBankingMode], a
	ld [MBC1SRamBank], a
	ret
	
CloseSRAM:
	xor a
	ld [MBC1SRamBankingMode], a
	ld [MBC1SRamEnable], a
	ret

LoadHighScoreFromSRAM:
	call OpenSRAM
	ld hl, $a000
    ld a, [hli]
    cp $20
    jr nz, CloseSRAM
    ld a, [hli]
    cp $48
    jr nz, CloseSRAM
    lda [H_HIGHSCORE], [hli]
    lda [H_HIGHSCORE+1], [hli]
    lda [H_HIGHSCORE+2], [hli]
    lda [H_GAMESBEATEN], [hli]
    lda [H_GAMESBEATEN+1], [hli]
    jp CloseSRAM

WriteHighScoreToSRAM:
	call OpenSRAM
	ld hl, $a000
    lda [hli], $20
    lda [hli], $48
    lda [hli], [H_HIGHSCORE]
    lda [hli], [H_HIGHSCORE+1]
    lda [hli], [H_HIGHSCORE+2]
    lda [hli], [H_GAMESBEATEN]
    lda [hli], [H_GAMESBEATEN+1]
    jp CloseSRAM

Start:
    di
    cp $11
    jr nz, .gb
.gbc
    ld a, 1
    jr .gotsystem
.gb
    xor a
.gotsystem
    ld [H_GBC], a
    
    ; palettes
    ld a, %11100100
    ld [rBGP], a
    ld a, %11110000
    ld [rOBP0], a
    ld a, %00111111
    ld [rOBP1], a
    
    xor a
    ld [rSCX], a
    ld [rSCY], a
    
    ld a, %11000111
    ld [rLCDC], a
    
    ei
    
    call DisableLCD
    
    ; seed the RNG
    ld hl, $C000
    ld l, [hl]
    ld a, [hl]
    push af
    
    ; fill the memory with zeroes
    ld hl, $C000
.loop
    ld a, 0
    ld [hli], a
    ld a, h
    cp $e0
    jr nz, .loop
    
    pop af
    ; set up the stack pointer
    ld sp, $dffe
    push af

    ld hl, $ff80
.loop2
    ld a, 0
    ld [hli], a
    ld a, l
    cp $fe
    jr nz, .loop2
    
    pop af
    ld [H_RNG1], a
    
    call WriteDMACodeToHRAM
    
    ; set up vblank copy offsets
    lda [H_FIRSTVBLANK], 1
    
    ;copy wBGPal, DefaultBGPal
    ;copy wOAMPal, DefaultOAMPal
    ;call CopyPals
    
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
    
    ld [$ffff], a
    ld a, %00000011
    ld [$ffff], a
    ei
    frame
    xor a
    ld [H_FIRSTVBLANK], a
    
    
    copy wTargetBGPal, DefaultBGPal
    copy wTargetOAMPal, DefaultOAMPal
    
    call SetUpBGScrolling
    call FadeFromWhite
    
    jp DoTitleScreenMenu

SetUpStatInterrupt:
    ld [rLYC], a
    lda [rSTAT], %01000000 ; hblank ly=lyc interrupt
    ret

SetUpBGScrolling:
    ld a, 7*8
    call SetUpStatInterrupt
    lda [wScrollBG], 1
    ret

DisableBGScrolling:
    xor a
    ld [rSTAT], a
    ld [wScrollBG], a
    ret

ScrollBG:
    ld a, [wScrollBG]
    and a
    ret z
    ld a, [H_TIMER]
    and %00111000
    srl a
    srl a
    srl a
    ld [wSCX2], a
    xor %00000111
    ;ld [wSCY2], a
    ret

DoTitleScreenMenu:
.menuloop
    frame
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

Continue:
TwoPlayers:
Scoreboard:
Options:
    ;call FadeToWhite
    ;jp Start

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
    
    jp InitGame

TitleTilemap:
    db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
    db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
    db $00, $00, $0f, $01, $02, $03, $04, $05, $06, $07, $08, $09, $0a, $0b, $0c, $0d, $0e, $00, $00, $00
    db $00, $00, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $1a, $1b, $1c, $1d, $1e, $1f, $00, $00
    db $00, $00, $20, $21, $22, $23, $24, $25, $26, $27, $28, $29, $2a, $2b, $2c, $2d, $2e, $2f, $00, $00
    db $00, $00, $30, $31, $32, $33, $34, $35, $36, $37, $38, $39, $3a, $3b, $3c, $3d, $3e, $3f, $00, $00
    db $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $7e, $7f, $00, $00, $00, $00, $00
TitleTilemapEnd

ModuloB:
.loop
    cp a, b
    ret c
    sub a, b
    jr .loop

DivB:
    ld c, 0
.loop
    cp a, b
    jr c, .ret
    sub a, b
    inc c
    jr .loop
.ret
    ld a, c
    ret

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

Modulo10: ; bc %= 10
.loop
    ld a, b
    and a
    jr nz, .nz
    ld a, c
    cp 10
    ret c
.nz
    ld a, c
    sub 10
    ld c, a
    jr nc, .loop
    dec b
    jr .loop

Div10: ; bc /= 10
    push de
    ld de, 0
.loop
    ld a, b
    and a
    jr nz, .nz
    ld a, c
    cp 10
    jr c, .ret
.nz
    ld a, c
    sub 10
    ld c, a
    jr nc, .ok
    dec b
.ok
    inc de
    jr .loop
.ret
    push de
    pop bc
    pop de
    ret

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
    addhlthrubc 16 - 4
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

DrawEmptyBoard:
    ld a, [H_GRIDW]
    ld b, a
    ld hl, wTilemap
.rowloop
    xor a
    push bc
    call DrawTile
    pop bc
    dec b
    jr nz, .rowloop
    
    ld hl, wTilemap
    call GetSizeOfRow
    add hl, bc
    ld e, l
    ld d, h
    ld hl, wTilemap
    ld a, [H_GRIDH]
    dec a
    ret z
.loop
    push af
    call GetSizeOfRow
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
    ld a, [hl]
    and a
    jr z, .donex
    ld b, a
    ld a, [H_CURADD]
    add l
    ld l, a
    ld a, [hl]
    and a
    jr z, .empty
    cp b
    jr z, .same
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

MoveGrid:
; a = direction
    ld [H_CURDIR], a
    
    call CanMoveGridDir
    ret z
    
    call PushAnimFrame
    xor a
    ld [H_CURANIMFRAME], a
    ld [H_PLUSSCORE], a
    ld [H_PLUSSCORE+1], a
    
    call PrepareDirVals
    
    movestep
    
.empty
    ld [hl], b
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
    jr .donex
.same
    bit 7, [hl]
    jr nz, .nothing
    inc [hl]
    ld a, [hl]
    set 7, [hl]
    call AddScore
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
    jr .donex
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
    ld a, 1
    ld [H_ANIMATE], a
    ld [H_FAST_VCOPY], a
    ld a, 1
    ld [H_ANIMSUB], a
    xor a
    ld [H_ANIMFRAME], a
    ; etc
    ld hl, wGrid
    call ClearMergeBits
    ;call UpdateTilemapScore ; do this after an animation
    call AddNewTile
    call PushAnimFrame
    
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

InitGame:
    call SetGridSize
    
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
    
    call AddNewTile
    call AddNewTile
    xor a
    ld [H_ANIMATE], a
    ld [H_ANIMDIR], a
    call UpdateTilemap
    call UpdateTilemapScore
    lda [H_FAST_VCOPY], 1
    ;ld a, 1
    ;ld [wGrid+5], a
    ;ld [wGrid+10], a
    
    ;ld a, %11100100
    ;ld [rBGP], a
    
    
    copy wTargetBGPal, DefaultBGPal
    copy wTargetOAMPal, DefaultOAMPal
    
    call FadeFromWhite
    ;hlcoord 0, 1
    ;ld a, $04
    ;ld b, $0e
    ;call WriteDataInc
    
.gameloop
    frame
    ld a, [H_ANIMATE]
    and a
    jr z, .input
    ; animate
    
    ld a, [H_GAMEOVER]
    and a
    jr nz, .forceanim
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
    ld a, [H_ANIMSUB]
    inc a
    ld [H_ANIMSUB], a
    cp b
    jr nz, .gameloop
.animsubdone
    
    xor a
    ld [H_ANIMSUB], a
    ld a, [H_ANIMFRAME]
    inc a
    ld [H_ANIMFRAME], a
    ld b, a
    ld a, [H_CURANIMFRAME]
    cp b
    jr nz, .gameloop
    xor a
    ld [wAnimBurstMode], a
    jr .doneanim
.skipanim
    lda [wAnimBurstMode], 1
.doneanim
    xor a
    ld [H_ANIMATE], a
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

DefaultBGPal:
    RGB 31, 31, 31
    RGB 32/3 * 2, 30, 32/3 * 2
    RGB 32/3, 18, 32/3
    RGB 0, 0, 0
DefaultBGPalEnd
    
DefaultOAMPal:
    RGB 31, 31, 31
    RGB 31, 31, 31
    RGB 0, 0, 0
    RGB 0, 0, 0
    
    RGB 31, 31, 31
    RGB 0, 0, 0
    RGB 0, 0, 0
    RGB 31, 31, 31
DefaultOAMPalEnd


Tiles:
    INCBIN "gfx/tiles.2bpp"
Sprites:
    INCBIN "gfx/sprites.interleave.2bpp"
MenuSprites:
    INCBIN "gfx/menu.interleave.2bpp"
MenuSpritesEnd
Title:
    INCBIN "gfx/title.2bpp"






