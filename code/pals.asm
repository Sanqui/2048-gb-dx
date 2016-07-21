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

huetorgbcolor: MACRO
    ld a, c
    sub 255 * \2/6
    cp 255 * 1/6 + 1
    jr c, .huetorgbcolor_1_\@
    ld a, c
    sub 255 * \3/6
    cp 255 * 1/6 + 1
    jr c, .huetorgbcolor_1_\@
    ld a, c
    sub 255 * \4/6
    cp 255 * 1/6 + 1
    jr c, .huetorgbcolor_s_\@
    ld a, c
    sub 255 * \5/6
    cp 255 * 1/6 + 1
    jr c, .huetorgbcolor_s_\@
.huetorgbcolor_0_\@
    xor a
    jr .huetorgbcolor_got_\@
.huetorgbcolor_1_\@
    ld a, 255
    jr .huetorgbcolor_got_\@
.huetorgbcolor_s_\@
    ld a, b
.huetorgbcolor_got_\@
ENDM

HueToRGB:
    ld a, [wHue]
    ; h = hue * 6
    ld c, a
    ; s = 1 - abs((h % 2) - 1)
    
    ; modulo 255 * 1/3
.modloop
    sub 255 * 2/6
    jr nc, .modloop
    add 255 * 1/6
    
    bit 7, a
    jr z, .positive
.negative
    cpl
    inc a
.positive
.zero
    ld b, a
    ld a, 255 * 1/6
    sub b
    cp -1
    jr nz, .notff
    inc a
.notff
    ld b, a
    add b
    add b
    add b
    add b
    add b
    ld b, a
    ld [wTmpS], a
    ; b = s
    
    huetorgbcolor red, 0, 5, 1, 4
    ld [wTmpR], a
    ld e, a
    huetorgbcolor green, 1, 2, 0, 3
    ld [wTmpG], a
    ld d, a
    huetorgbcolor blue, 3, 4, 2, 5
    ld [wTmpB], a
    ld l, a
    
    ret

RGB8ToRGB5:
    lda e, [wTmpR]
    lda d, [wTmpG]
    lda l, [wTmpB]
.genr
    ld a, e
    srl a
    srl a
    srl a
    ld e, a

.gengr
    ld a, d
    srl a
    srl a
    srl a
    ld d, a
    swap a
    sla a
    and %11100000
    
    or e
    ld e, a

.gengb
    ld a, d
    srl a
    srl a
    srl a
    and %00000011
    ld d, a

.genb
    ld a, l
    srl a
    srl a
    srl a
    sla a
    sla a
    or d
    ld d, a
    
    ret
    
GenHuePalette:
; de: target palette
    push de
    call HueToRGB
    pop de
    ld hl, wR
    ld a, [wTmpR]
    ld [hli], a
    ld a, [wTmpG]
    ld [hli], a
    ld a, [wTmpB]
    ld [hli], a
    
    ld b, 255/8 * 7
    call RestoreTmpColorsAdd
    call GenHueShade
    ld b, 255/2
    call RestoreTmpColorsAdd
    call GenHueShade
    ld b, 255/2
    call RestoreTmpColorsSub
    call GenHueShade
    ld b, 256/8 * 7
    call RestoreTmpColorsSub
    call GenHueShade
    
    ret

GenHueShade:
    push de
    call RGB8ToRGB5
    pop hl
    
    lda [hli], e
    lda [hli], d
    ld e, l
    ld d, h
    ret

RestoreTmpColorsSub:
    ld hl, wTmpR
    ld a, [wR]
    sub b
    jr nc, .ncr
    xor a
.ncr
    ld [hli], a
    ld a, [wG]
    sub b
    jr nc, .ncg
    xor a
.ncg
    ld [hli], a
    ld a, [wB]
    sub b
    jr nc, .ncb
    xor a
.ncb
    ld [hl], a
    ret

RestoreTmpColorsAdd:
    ld hl, wTmpR
    ld a, [wR]
    add b
    jr nc, .ncr
    ld a, $ff
.ncr
    ld [hli], a
    ld a, [wG]
    add b
    jr nc, .ncg
    ld a, $ff
.ncg
    ld [hli], a
    ld a, [wB]
    add b
    jr nc, .ncb
    ld a, $ff
.ncb
    ld [hl], a
    ret





