; Eight 16x16 hardware sprites, spelling TYO - 88 in the original
; arrangement. Keep the two independent phase tables and staggered starts.
InitSprites:
        lea SpriteRecords,a0
        lea SpriteInitialPositions(pc),a1
        moveq #7,d0
.pos:
        move.l (a1)+,(a0)
        lea 72(a0),a0
        dbra d0,.pos
        move.w #DirectorSpriteYStride,DirectorSpriteYOffset
        move.w #DirectorSpriteXStride,DirectorSpriteXOffset
        rts

; Two separately resampled cyclic trajectories, retaining the original
; stagger and amplitude. Use both horizontal position bits for 1px motion.
TickSprites:
        lea SpriteRecords,a0
        lea DirectorSpriteYTable(pc),a1
        lea DirectorSpriteXTable(pc),a2
        move.w DirectorSpriteYOffset,d2
        adda.w d2,a1
        move.w DirectorSpriteXOffset,d3
        adda.w d3,a2
        moveq #7,d0
.loop:
        move.b (a1)+,d1
        move.b d1,(a0)
        addi.b #16,d1
        move.b d1,2(a0)
        move.b (a2)+,1(a0)
        move.b (a2)+,3(a0)
        lea 72(a0),a0
        dbra d0,.loop
        addi.w #DirectorSpriteYStride,d2
        cmpi.w #DirectorSpriteYEnd-DirectorSpriteYTable,d2
        bne.s .saveY
        moveq #0,d2
.saveY:
        move.w d2,DirectorSpriteYOffset
        addi.w #DirectorSpriteXStride,d3
        cmpi.w #DirectorSpriteXEnd-DirectorSpriteXTable,d3
        bne.s .saveX
        moveq #0,d3
.saveX:
        move.w d3,DirectorSpriteXOffset
        rts

; Original positions and byte-delta tables remain the generator's input.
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

DirectorSpriteMotionEnd:
        include "src/director-motion.i"
