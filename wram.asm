SECTION "Tilemap and Sprites", WRAM0[$c000]
wTilemap:
    ds $200
wOAM:
    ds $100
    
SECTION "Shadow", WRAM0
wSCY: ds 1
wSCX: ds 1

wSCY2: ds 1
wSCX2: ds 1

SECTION "wSCYn", WRAM0[$c400]
wSCYn: ds 160 ; must be aligned
SECTION "wSCXn", WRAM0[$c500]
wSCXn: ds 160 ; must be aligned

SECTION "Palettes", WRAM0
wBGPal:
    ds 8*8
wOAMPal:
    ds 8*8
wOAMPalEnd

wTargetBGPal:
    ds 8*8
wTargetOAMPal:
    ds 8*8

wTargetR: ds 1
wTargetG: ds 1
wTargetB: ds 1

wVCopyBGPal: ds 1

SECTION "Game", WRAM0[$c800]
wGrid: ; MUST be aligned to 00
    ds $80
wGridEnd
wAnimFrame: ; MUST be aligned $80 above wGrid
    ds $80
wAnimFrames:
    ds $20 * (6 + 1 + 1)

wAnimScoreTiles:
    ds $10
    
wUndoGrid:
    ds $80
wUndoGridEnd

SECTION "Options", WRAM0
wHue: ds 1

wTmpS: ds 1
wTmpR: ds 1
wTmpG: ds 1
wTmpB: ds 1

wR: ds 1
wG: ds 1
wB: ds 1

SECTION "Game settings", WRAM0
wRhythmMode: ds 1
wRhythmFrames: ds 1
wPanicTimeout: ds 1
wUndoEnabled: ds 1
wNumTilesAdded: ds 1
; some hram values too ...

SECTION "Game cache", WRAM0
wGridSize: ds 1
wSmallerTiles: ds 1

SECTION "Game state", WRAM0
wCurRhythmFrames: ds 1
wPanic: ds 1
wUndoPossible: ds 1
wLastSpawnLocations: ds 8
wLastScore: ds 3

wFrames: ds 1
wSeconds: ds 1
wMinutes: ds 1
wHours: ds 1

SECTION "Game temp", WRAM0
wCurRenderRow: ds 1
wCurPrimarySize: ds 1
wCurSecondarySize: ds 1
wCurReverseAdd: ds 1
wAnimBurstMode: ds 1
wAnimCanBeSkipped: ds 1
wAnimFinalFrame: ds 1

wGameOverTimeout: ds 1

wLastAnimFrames: ds 1
wAnimReverse: ds 1

wEmptyRowTilemapCache: ds $40
wEmptyRowTilemapSize: ds 1

SECTION "Params", WRAM0
wScrollYAmount: ds 1
wScrollXAmount: ds 1

SECTION "Backup Variables", WRAM0
wSPTmp: ds 2

SECTION "menu", WRAM0
wMainMenuOption: ds 1
wScrollBG: ds 1

wMenuAnimFrame: ds 1

SECTION "Serial", WRAM0

wSerialRecv: ds 1
wSerialPokeWait: ds 1
wSerialMaster: ds 1



