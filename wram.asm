SECTION "Tilemap and Sprites", WRAM0[$c000]
wTilemap:
    ds $200
wOAM:
    ds $100

SECTION "Palettes", WRAM0
wBGPal:
    ds 8*8
wOAMPal:
    ds 8*8    

SECTION "Game", WRAM0[$c800]
wGrid: ; MUST be aligned to 00
    ds $80
wAnimFrame:
    ds $80
wAnimFrames:
    ds $100

wAnimScoreTiles:
    ds $10

SECTION "Backup Variables", WRAM0
wSPTmp: ds 2

SECTION "menu", WRAM0
wMainMenuOption: ds 1
