; Original two-plane logo, 190-line Copper gradients, and variable-speed
; one-pixel blitter scroll with per-rasterline horizontal distortion.
PrepareDisplay:
        lea CopperProgram,a2
        lea CopperHead(pc),a0
        move.w #(CopperHeadEnd-CopperHead)/4-1,d0
.head:
        move.l (a0)+,(a2)+
        dbra d0,.head
        move.l #$2901fffe,d0
        move.w #189,d2
.next:
        lea GradientOrange(pc),a3
        lea GradientBlue(pc),a5
        moveq #13,d1
.row:
        move.l d0,(a2)+
        move.w #$0184,(a2)+
        move.w (a3)+,(a2)+
        move.w #$0182,(a2)+
        move.w (a5)+,(a2)+
        addi.l #$01000000,d0
        dbra d2,.more
        bra.s .done
.more:
        dbra d1,.row
        bra.s .next
.done:
        lea CopperMiddle(pc),a0
        move.w #(CopperMiddleEnd-CopperMiddle)/4-1,d0
.middle:
        move.l (a0)+,(a2)+
        dbra d0,.middle
        ; 29 rasterlines after the PAL 255/256 boundary. Each row
        ; contains BPLCON1, WAIT and a colour write, exactly 12 bytes.
        move.w #$0101,d0
        move.w #$00ff,d3
        move.w #28,d2
.waveGroup:
        lea GradientScroll(pc),a4
        moveq #13,d1
.wave:
        move.w #$0102,(a2)+
        move.w d3,(a2)+
        move.w d0,(a2)+
        move.w #$fffe,(a2)+
        move.w #$0182,(a2)+
        move.w (a4)+,(a2)+
        btst #0,d2
        beq.s .sameFine
        subi.b #$11,d3
.sameFine:
        addi.w #$0100,d0
        dbra d2,.moreWave
        bra.s .finishWave
.moreWave:
        dbra d1,.wave
        bra.s .waveGroup
.finishWave:
        move.l #$01000200,(a2)+
        move.l #$fffffffe,(a2)+

        lea CopperProgram,a0
        move.l #LogoPlanes,d0
        bsr.w CopperPointer
        lea 8(a0),a0
        move.l #LogoPlanes+$1d10,d0
        bsr.w CopperPointer
        lea CopperProgram+(SpritePointers-CopperHead),a0
        lea SpriteChannelOrder(pc),a1
        moveq #7,d1
.spritePtr:
        moveq #0,d0
        move.b (a1)+,d0
        mulu #72,d0
        addi.l #SpriteRecords,d0
        bsr.w CopperPointer
        lea 8(a0),a0
        dbra d1,.spritePtr
        lea CopperProgram+(CopperHeadEnd-CopperHead)+190*12+(ScrollPointers-CopperMiddle),a0
        move.l #ScrollPlaneA-48,d0
        bsr.w CopperPointer
        lea 8(a0),a0
        move.l #ScrollPlaneB-48,d0
        bsr.w CopperPointer
        move.l #ScrollText,ScrollCursor
        clr.b ScrollTick
        move.b #8,ScrollWidth
        move.b #3,ScrollSpeed
        move.l #WaveC,WaveCursor
        move.l #WaveC,WaveSelection
        ; Capture the initial fine-shift ramp into un-interpolated history.
        lea CopperProgram+(CopperHeadEnd-CopperHead)+190*12+(CopperMiddleEnd-CopperMiddle)+3,a0
        lea WaveHistory,a1
        moveq #28,d0
.captureWave:
        move.b (a0),(a1)+
        lea 12(a0),a0
        dbra d0,.captureWave
        clr.b WaveHalf
        rts

CopperPointer:
        move.w d0,6(a0)
        swap d0
        move.w d0,2(a0)
        rts

; Historical f9f0 shifts one pixel left using dest=source-2.
; Amiga ignores the low bit of each Blitter modulo word; the recovered
; original set both modulo words to one, so keep that programming.
TickScroller:
        bsr.w WaitBlitter
        clr.w BLTCON1
        move.l #$ffffffff,BLTAFWM
        move.w #1,BLTAMOD
        move.w #1,BLTDMOD
        moveq #0,d6
        move.b ScrollSpeed,d5
        ; One notch slower without changing the historical command state.
        cmpi.b #1,d5
        bls.s .step
        subq.b #1,d5
.step:
        move.w #$f9f0,BLTCON0
        move.l #ScrollPlaneA,BLTAPTH
        move.l #ScrollPlaneA-2,BLTDPTH
        move.w #$0799,BLTSIZE
        bsr.w WaitBlitter
        move.l #ScrollPlaneB,BLTAPTH
        move.l #ScrollPlaneB-2,BLTDPTH
        move.w #$0799,BLTSIZE
        bsr.w WaitBlitter
        addq.b #1,ScrollTick
        tst.b d6
        bne.s .more
        move.b ScrollTick,d0
        cmp.b ScrollWidth,d0
        bne.s .more
        clr.b ScrollTick
        bsr.w InsertGlyph
        moveq #1,d6
.more:
        subq.b #1,d5
        bne.s .step
        rts

; The original text contains explicit in-band effects:
; '<' / '>' increment/decrement speed; 'a'..'e' select wave sequences.
; Consume these without drawing; unknown glyphs are rendered as spaces.
InsertGlyph:
        move.l ScrollCursor,a0
        moveq #32,d0
        cmpa.l #ScrollTextEnd,a0
        bhs.s .store
        move.b (a0)+,d0
        cmpa.l #ScrollTextEnd,a0
        blo.s .store
        lea ScrollText,a0
.store:
        move.l a0,ScrollCursor
        cmpi.b #'<',d0
        beq.w .faster
        cmpi.b #'>',d0
        beq.w .slower
        cmpi.b #'a',d0
        beq.w .waveA
        cmpi.b #'b',d0
        beq.w .waveB
        cmpi.b #'c',d0
        beq.w .waveC
        cmpi.b #'d',d0
        beq.w .waveD
        cmpi.b #'e',d0
        beq.w .waveE
        cmpi.w #32,d0
        blo.s .blank
        cmpi.w #91,d0
        bls.s .valid
.blank:
        moveq #32,d0
.valid:
        sub.w #32,d0
        lea GlyphWidths(pc),a5
        move.b 0(a5,d0.w),ScrollWidth
        ; Add one low-resolution pixel of tracking; keep the original glyphs.
        addq.b #1,ScrollWidth
        divu #10,d0
        moveq #0,d1
        move.w d0,d1
        mulu #1120,d1
        swap d0
        andi.l #$ffff,d0
        lsl.l #2,d0
        add.l d1,d0
        lea ScrollFont,a0
        adda.l d0,a0
        lea ScrollPlaneA+46,a1
        bsr.w CopyGlyph
        lea $1a40(a0),a0
        lea ScrollPlaneB+46,a1
        bsr.w CopyGlyph
        rts
.faster:
        cmpi.b #13,ScrollSpeed
        bhs.w InsertGlyph
        addq.b #1,ScrollSpeed
        bra.w InsertGlyph
.slower:
        cmpi.b #1,ScrollSpeed
        bls.w InsertGlyph
        subq.b #1,ScrollSpeed
        bra.w InsertGlyph
.waveA:
        move.l #WaveA,WaveSelection
        bra.w InsertGlyph
.waveB:
        move.l #WaveB,WaveSelection
        bra.w InsertGlyph
.waveC:
        move.l #WaveC,WaveSelection
        bra.w InsertGlyph
.waveD:
        move.l #WaveD,WaveSelection
        bra.w InsertGlyph
.waveE:
        move.l #WaveE,WaveSelection
        bra.w InsertGlyph

CopyGlyph:
        move.l a0,a2
        moveq #27,d1
.rows:
        move.l (a2),(a1)
        lea 40(a2),a2
        lea 50(a1),a1
        dbra d1,.rows
        rts

; Propagate the original wave through the 29 rows at half speed.
; Every intervening PAL field interpolates between adjacent integer-row
; states rather than simply holding the previous image.
TickScrollWave:
        lea CopperProgram+(CopperHeadEnd-CopperHead)+190*12+(CopperMiddleEnd-CopperMiddle)+3,a0
        lea WaveHistory,a2
        tst.b WaveHalf
        bne.s .advance
        move.l WaveCursor,a1
        moveq #0,d2
        move.b (a1),d2
        andi.w #15,d2
        moveq #28,d0
.interpolate:
        moveq #0,d1
        move.b (a2)+,d1
        move.w d1,d3
        andi.w #15,d1
        add.w d2,d1
        addq.w #1,d1
        lsr.w #1,d1
        move.b d1,d2
        lsl.b #4,d1
        or.b d2,d1
        move.b d1,(a0)
        lea 12(a0),a0
        move.w d3,d2
        andi.w #15,d2
        dbra d0,.interpolate
        move.b #1,WaveHalf
        rts
.advance:
        clr.b WaveHalf
        lea 29(a2),a1
        moveq #27,d0
.shiftHistory:
        move.b -2(a1),-(a1)
        dbra d0,.shiftHistory
        move.l WaveCursor,a1
        move.b (a1)+,(a2)
        cmpi.b #$0f,(a1)
        bne.s .continue
        move.l WaveSelection,a1
.continue:
        move.l a1,WaveCursor
        moveq #28,d0
.render:
        move.b (a2)+,(a0)
        lea 12(a0),a0
        dbra d0,.render
        rts

WaitBlitter:
        tst.w DMACONR
.wait:
        btst #6,DMACONR
        bne.s .wait
        rts

; The historical routine revealed/erased random byte/word columns across
; 255 rows with a stride of 42 bytes. Keep that geometry and sweep count.
; Use a private deterministic LFSR rather than modifying the OS CIA timer.
; D6 = 0 reveal, nonzero erase; guard buffers cover the negative offsets.
DissolveLogo:
        move.w #$ace1,RandomState
        move.w #250,d5
.sweep:
        moveq #0,d0
        move.w RandomState,d0
        lsr.w #1,d0
        bcc.s .feedbackDone
        eori.w #$b400,d0
.feedbackDone:
        move.w d0,RandomState
        andi.w #$ff,d0
        lea LogoArtworkGuard,a0
        lea LogoGuard,a1
        lea LogoArtworkGuard+$1d10,a2
        lea LogoGuard+$1d10,a3
        tst.w d6
        beq.s .copyInit
        andi.w #$fe,d0
.copyInit:
        adda.w d0,a0
        adda.w d0,a1
        adda.w d0,a2
        adda.w d0,a3
        move.w #254,d1
.row:
        tst.w d6
        bne.s .erase
        move.b (a0),(a1)
        move.b (a2),(a3)
        bra.s .advance
.erase:
        clr.w (a1)
        clr.w (a3)
.advance:
        lea 42(a0),a0
        lea 42(a1),a1
        lea 42(a2),a2
        lea 42(a3),a3
        dbra d1,.row
        move.w d5,d4
.delay:
        subq.w #1,d4
        bne.s .delay
        subq.w #1,d5
        bne.s .sweep
        lea LogoArtwork,a0
        lea LogoPlanes,a1
        move.w #$4000/4-1,d0
.finish:
        tst.w d6
        bne.s .clear
        move.l (a0)+,(a1)+
        bra.s .nextLong
.clear:
        clr.l (a1)+
.nextLong:
        dbra d0,.finish
        rts


        even
GradientBlue:
        dc.w $000f,$022f,$045f,$056f,$067f,$078f,$089f,$09af
        dc.w $089f,$078f,$067f,$056f,$045f,$022f
GradientOrange:
        dc.w $0ff0,$0ec0,$0d90,$0c80,$0a70,$0960,$0850,$0740
        dc.w $0850,$0960,$0a70,$0c80,$0d90,$0ec0
GradientScroll:
        dc.w $0fff,$0ddd,$0aaa,$0999,$0888,$0777,$0666,$0555
        dc.w $0666,$0777,$0888,$0999,$0aaa,$0ddd
GlyphWidths:
        dc.b $16,$12,$1e,$1e,$1e,$1e,$1e,$12,$15,$15,$1f,$1e,$12,$1e,$11,$1f
        dc.b $1e,$18,$1e,$1e,$1e,$1e,$1e,$1e,$1e,$1e,$11,$1e,$1f,$1f,$1e,$1e
        dc.b $1e,$1b,$1e,$1d,$1d,$1e,$1e,$1e,$1e,$12,$18,$1e,$1e,$1e,$1e,$1e
        dc.b $1e,$1e,$1b,$1e,$1e,$1e,$1e,$1e,$1e,$1e,$1e,$1e
WaveA:
        dc.b $88,$99,$bb,$cc,$dd,$ee,$ee,$ff,$ff,$ff,$ff,$ff,$ff,$ee,$ee,$dd
        dc.b $cc,$bb,$99,$88,$77,$55,$44,$33,$22,$11,$00,$00,$00,$00,$00,$00
        dc.b $11,$22,$33,$44,$55,$77,$0f
WaveB:
        dc.b $88,$99,$aa,$bb,$cc,$dd,$ee,$ff,$ee,$dd,$cc,$bb,$aa,$99,$88,$77
        dc.b $66,$55,$44,$33,$22,$11,$00,$11,$22,$33,$44,$55,$66,$77,$0f
WaveC:
        dc.b $88,$0f
WaveD:
        dc.b $88,$99,$99,$99,$aa,$aa,$bb,$bb,$bb,$bb,$bb,$bb,$bb,$aa,$aa,$99
        dc.b $99,$99,$88,$77,$77,$77,$66,$66,$66,$55,$55,$55,$55,$55,$55,$55
        dc.b $66,$66,$77,$77,$77,$0f
WaveE:
        dc.b $88,$99,$aa,$bb,$bb,$cc,$cc,$dd,$dd,$dd,$dd,$dd,$cc,$cc,$bb,$bb
        dc.b $aa,$99,$88,$77,$66,$55,$55,$44,$44,$33,$33,$33,$33,$33,$44,$44
        dc.b $55,$55,$66,$77,$0f
        even
CopperHead:
        dc.w $00e0,$0000
        dc.w $00e2,$0000
        dc.w $00e4,$0000
        dc.w $00e6,$0000
        dc.w $0104,$003f
        dc.w $0100,$2200
        dc.w $0102,$0000
        dc.w $0108,$0000
        dc.w $010a,$0000
        dc.w $008e,$2c61
        dc.w $0090,$2ce1
        dc.w $0092,$0038
        dc.w $0094,$00d0
        dc.w $0180,$0000
        dc.w $0182,$00f0
        dc.w $0184,$0f00
SpritePointers:
        dc.w $0120,$0000
        dc.w $0122,$0000
        dc.w $0124,$0000
        dc.w $0126,$0000
        dc.w $0128,$0000
        dc.w $012a,$0000
        dc.w $012c,$0000
        dc.w $012e,$0000
        dc.w $0130,$0000
        dc.w $0132,$0000
        dc.w $0134,$0000
        dc.w $0136,$0000
        dc.w $0138,$0000
        dc.w $013a,$0000
        dc.w $013c,$0000
        dc.w $013e,$0000
        dc.w $01a2,$0fff
        dc.w $01a4,$000f
        dc.w $01a6,$0fff
        dc.w $01aa,$0fff
        dc.w $01ac,$000f
        dc.w $01ae,$0fff
        dc.w $01b2,$0fff
        dc.w $01b4,$000f
        dc.w $01b6,$0fff
        dc.w $01ba,$0fff
        dc.w $01bc,$000f
        dc.w $01be,$0fff
CopperHeadEnd:
CopperMiddle:
        dc.w $0182,$0000
        dc.w $0184,$0000
        dc.w $fe01,$fffe
        dc.w $0100,$0200
        dc.w $0108,$0004
        dc.w $010a,$0004
        dc.w $0092,$0028
        dc.w $0094,$00e0
        dc.w $0100,$2200
        dc.w $ffe1,$fffe
ScrollPointers:
        dc.w $00e0,$0000
        dc.w $00e2,$0000
        dc.w $00e4,$0000
        dc.w $00e6,$0000
        dc.w $0001,$fffe
        dc.w $0184,$000f,$0186,$000f
CopperMiddleEnd:
