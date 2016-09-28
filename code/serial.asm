SERIAL_HANDSHAKE1 EQU $20
SERIAL_HANDSHAKE2 EQU $48

SERIAL_OK EQU $01

SerialHandler:
    ld a, [rSB]
    ld [wSerialRecv], a
    reti

ListenSerial:
    ld a, $80
    ld [rSC], a
    ret

PokeSerial:
    dbg "poking serial with %A%"
    ld [rSB], a
    ld a, $81
    ld [rSC], a
    ret
