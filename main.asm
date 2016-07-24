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
    
SECTION "code", HOME

INCLUDE "code/vblank.asm"
INCLUDE "code/math.asm"
INCLUDE "code/oam.asm"
INCLUDE "code/pals.asm"
INCLUDE "code/title.asm"
INCLUDE "code/game_logic.asm"
INCLUDE "code/game_render.asm"
INCLUDE "code/game_over.asm"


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

WaitForKey:
.loop
    frame
    ld a, [H_JOYNEW]
    and a, %00001001 ; A or START
    jr z, .loop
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
    ld hl, $ff80
    ld b, $7e
    ld a, [hli]
.rngseedloop
    add [hl]
    inc hl
    dec b
    jr nz, .rngseedloop
    push af
    
    ld hl, $C000
    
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
    call GetRNG
    ld [wHue], a
    
    jp InitTitle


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
    ld [wSCXn+7*8], a
    xor %00000111
    ;ld [wSCY2], a
    ret


Tiles:
    INCBIN "gfx/tiles.2bpp"
Sprites:
    INCBIN "gfx/sprites.interleave.2bpp"
MenuSprites:
    INCBIN "gfx/menu.interleave.2bpp"
MenuSpritesEnd
Title:
    INCBIN "gfx/title.2bpp"






