        include "src/hardware.i"
        section VampireCode,code
        xdef Start,DemoLoop
; Refined Vampire's Empire intro. All historical RAM addresses replaced
; with linker-relocated symbols; DMA-visible buffers are CHIP hunks.
Start:
        movem.l d2-d7/a2-a6,-(sp)
        move.l 4.w,a6
        lea GraphicsName(pc),a1
        moveq #0,d0
        jsr OpenLibrary(a6)
        move.l d0,GraphicsBase
        beq.w NoGraphics
        bsr.w ReservePaula
        tst.l d0
        bne.w CloseBusy
        move.l GraphicsBase,a6
        jsr OwnBlitter(a6)
        jsr WaitBlit(a6)
        move.w DMACONR,d0
        andi.w #$07ff,d0
        move.w d0,SavedDMA
        move.l GfxView(a6),SavedView
        move.l GfxLOF(a6),SavedLOF
        suba.l a1,a1
        jsr LoadView(a6)
        jsr WaitTOF(a6)
        jsr WaitTOF(a6)
        move.l 4.w,a6
        jsr Forbid(a6)
        move.w #$05af,DMACON
        move.w #$8640,DMACON
        bsr.w PrepareDisplay
        bsr.w InitSprites
        move.l GraphicsBase,a6
        move.l #CopperProgram,GfxLOF(a6)
        move.l #CopperProgram,COP1LC
        clr.w COPJMP1
        move.w #$8380,DMACON
        moveq #0,d6
        bsr.w DissolveLogo
        move.w #$8020,DMACON
        bsr.w TakePaulaRegisters
        jsr MusicStart

DemoLoop:
        bsr.w WaitFrame
        jsr MusicTick
        jsr TickScroller
        jsr TickScrollWave
        jsr TickSprites
        btst #6,CIAA_PRA
        bne.s DemoLoop

        jsr MusicStop
        bsr.w WaitBlitter
        move.w #$05af,DMACON
        bsr.w RestorePaulaRegisters
        move.l GraphicsBase,a6
        move.l SavedLOF,GfxLOF(a6)
        move.l SavedView,a1
        jsr LoadView(a6)
        move.l GfxCopInit(a6),COP1LC
        move.l GfxCopInit(a6),COP2LC
        clr.w COPJMP1
        move.w #$07ff,DMACON
        move.w SavedDMA,d0
        ori.w #$8000,d0
        move.w d0,DMACON
        move.l 4.w,a6
        jsr Permit(a6)
        move.l GraphicsBase,a6
        jsr WaitTOF(a6)
        jsr WaitTOF(a6)
        jsr DisownBlitter(a6)
        bsr.w ReleasePaula
        moveq #0,d7
        bra.s CloseGraphics
CloseBusy:
        moveq #20,d7
CloseGraphics:
        move.l 4.w,a6
        move.l GraphicsBase,a1
        jsr CloseLibrary(a6)
        move.l d7,d0
        bra.s ReturnDOS
NoGraphics:
        moveq #20,d0
ReturnDOS:
        movem.l (sp)+,d2-d7/a2-a6
        rts

WaitFrame:
.high:
        btst #0,VPOSR+1
        beq.s .high
.low:
        btst #0,VPOSR+1
        bne.s .low
        rts

GraphicsName: dc.b "graphics.library",0
        even
        include "src/audio-device.s"
        include "src/display.s"
        include "src/sprites.s"

        section VampireData,data
LogoArtworkGuard: dcb.b $af0,0
LogoArtwork: incbin "assets/display/logo-planes.bin"
ScrollFont: incbin "assets/display/scroll-font-planes.bin"
ScrollText: incbin "assets/scrolltext.txt"
ScrollTextEnd:
        even

        section VampireState,bss
GraphicsBase: ds.l 1
SavedView: ds.l 1
SavedLOF: ds.l 1
SavedDMA: ds.w 1
SavedPaulaIRQ: ds.w 1
SavedModulation: ds.w 1
ScrollCursor: ds.l 1
ScrollTick: ds.b 1
ScrollWidth: ds.b 1
ScrollSpeed: ds.b 1
        even
WaveCursor: ds.l 1
WaveSelection: ds.l 1
RandomState: ds.w 1
DirectorSpriteYOffset: ds.w 1
DirectorSpriteXOffset: ds.w 1
WaveHistory: ds.b 29
WaveHalf: ds.b 1
AudioPort: ds.b 34
AudioIO: ds.b 68

        section VampireDMA,bss_c
CopperProgram: ds.b 3072
LogoGuard: ds.b $af0
LogoPlanes: ds.b $4000
ScrollGuard: ds.b 48
ScrollPlaneA: ds.b $600
ScrollPlaneB: ds.b $600

        section VampireSpriteData,data_c
SpriteRecords: incbin "assets/display/tyo-sprite-records.bin"
        even
        include "src/music.s"
