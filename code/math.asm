ModuloC: ; modulo c
.loop
    cp a, c
    ret c
    sub a, c
    jr .loop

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

AdvanceGaloisLFSR:
; from https://en.wikipedia.org/wiki/Linear-feedback_shift_register#Galois_LFSRs
    ld hl, H_RNG2
    sra [hl]
    dec hl
    rr [hl]
    ret nc
    ld a, [H_RNG2]
    xor $B4
    ld [H_RNG2], a
    ret

GetRNG:
    call AdvanceGaloisLFSR
    ld a, [rDIV]
    ld b, a
    ld a, [H_RNG1]
    xor b
    ld [H_RNG1], a
    ret

