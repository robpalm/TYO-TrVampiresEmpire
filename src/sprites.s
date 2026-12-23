; Eight 16x16 hardware sprites, spelling TYO - 88 in the original
; arrangement. Keep the two independent phase tables and staggered starts.
InitSprites:
        lea SpriteRecords,a0
        lea SpriteInitialPositions(pc),a1
        lea SpriteYCursor,a2
        lea SpriteXCursor,a3
        lea SpriteYFlags,a4
        lea SpriteXFlags,a5
        lea SpriteYMotion+14(pc),a6
        lea SpriteXMotion+14(pc),a1
        moveq #7,d0
.init:
        move.l a6,(a2)+
        move.l a1,(a3)+
        subq.l #2,a6
        subq.l #2,a1
        clr.b (a4)+
        clr.b (a5)+
        dbra d0,.init
        lea SpriteInitialPositions(pc),a1
        moveq #7,d0
.pos:
        move.l (a1)+,(a0)
        lea 72(a0),a0
        dbra d0,.pos
        rts

TickSprites:
        bsr.w TickSpritesY
        bsr.w TickSpritesY
        bsr.w TickSpritesX
        rts

TickSpritesY:
        lea SpriteRecords,a0
        lea SpriteYFlags,a3
        lea SpriteYCursor,a2
        move.l a3,a4
        moveq #7,d0
.loop:
        move.l (a2),a1
        btst #5,SpriteYFlags
        bne.s .advance
        btst #2,(a4)
        beq.s .read
.advance:
        addq.l #1,a1
.read:
        move.b (a1),d1
        btst #1,(a3)
        beq.s .positive
        sub.b d1,(a0)
        btst #5,SpriteYFlags
        bne.s .phase
        sub.b d1,2(a0)
        bra.s .phase
.positive:
        add.b d1,(a0)
        btst #5,SpriteYFlags
        bne.s .phase
        add.b d1,2(a0)
.phase:
        cmpi.b #$ff,(a1)
        bne.s .store
        lea SpriteYMotion(pc),a1
        bchg #1,(a3)
.store:
        move.l a1,(a2)+
        lea 72(a0),a0
        addq.l #1,a3
        dbra d0,.loop
        bchg #2,(a4)
        rts

TickSpritesX:
        lea SpriteRecords,a0
        lea SpriteXFlags,a3
        lea SpriteXCursor,a2
        move.l a3,a4
        moveq #7,d0
.loop:
        move.l (a2),a1
        btst #5,SpriteXFlags
        bne.s .advance
        btst #2,(a4)
        beq.s .read
.advance:
        addq.l #1,a1
.read:
        move.b (a1),d1
        btst #1,(a3)
        beq.s .positive
        sub.b d1,1(a0)
        bra.s .phase
.positive:
        add.b d1,1(a0)
.phase:
        cmpi.b #$ff,(a1)
        bne.s .store
        lea SpriteXMotion(pc),a1
        bchg #1,(a3)
.store:
        move.l a1,(a2)+
        lea 72(a0),a0
        addq.l #1,a3
        dbra d0,.loop
        bchg #2,(a4)
        rts

SpriteInitialPositions:
        dc.l $8fb49f00,$7fac8f00,$6f9c7f00,$5f8c6f00
        dc.l $537c6300,$49705900,$41665100,$3d624d00
SpriteChannelOrder: dc.b 0,1,4,3,2,5,6,7
        even
SpriteYMotion:
        dc.b $00,$01,$01,$02,$02,$02,$03,$03,$03,$03,$04,$04,$04,$04,$04,$04
        dc.b $04,$04,$04,$03,$03,$03,$03,$02,$02,$02,$01,$01,$00,$00,$ff,$ff
SpriteXMotion:
        dc.b $00,$01,$02,$02,$03,$03,$03,$04,$04,$04,$04,$03,$03,$03,$02,$02
        dc.b $01,$00,$ff,$ff
        even
