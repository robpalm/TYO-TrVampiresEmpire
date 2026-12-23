        section ReplayCode,code
; Soundtracker V2-era original replay, recovered from $5da36-$5dfd5.
; The module's 6-tick schedule, effects and DMA restart delay are retained.
; Called exactly once per PAL VBlank by the refined main loop.

MusicStart:
        MOVE.L #MusicSamples+$0,Instrument1
        MOVE.L #MusicSamples+$26ac,Instrument2
        MOVE.L #MusicSamples+$4588,Instrument3
        MOVE.L #MusicSamples+$6c34,Instrument4
        MOVE.L #MusicSamples+$8d68,Instrument5
        MOVE.L #MusicSamples+$a8c0,Instrument6
        MOVE.L #MusicSamples+$cf6c,Instrument7
        MOVE.L #MusicSamples+$d73c,Instrument8
        MOVE.L #MusicSamples+$db88,Instrument9
        MOVE.L #MusicSamples+$e358,Instrument10
        MOVE.L #MusicSamples+$ec54,Instrument11
        MOVE.L #MusicSamples+$f80c,Instrument12
        MOVE.L #MusicSamples+$0,Instrument13
        MOVE.L #MusicSamples+$0,Instrument14
        MOVE.L #MusicSamples+$0,Instrument15
        MOVEA.L #Instrument1,A0
        CLR.L D0
ClearSampleStarts:
        MOVEA.L 0(A0,D0.W),A1
        CLR.L (A1)
        ADDQ.W #4,D0
        CMP.L #$0000003c,D0
        BNE.S ClearSampleStarts
        MOVE.W #$0000,AUD0VOL
        MOVE.W #$0000,AUD1VOL
        MOVE.W #$0000,AUD2VOL
        MOVE.W #$0000,AUD3VOL
; Original toggled an opcode to chain to a hidden blocking alert; omit that unsupported side-effect.
        CLR.L SongPosition
        CLR.L PatternOffset
        CLR.L CurrentRowOffset
        MOVE.B MusicScore+470,SongLengthWord+1
        MOVE.B MusicScore+471,SongLengthWord+3
        RTS
MusicTick:
        ADDQ.L #1,ReplayTickCounter
        MOVE.L ReplaySpeed,D0
        CMP.L ReplayTickCounter,D0
        BNE.S ApplyEffects
        CLR.L ReplayTickCounter
        BRA.W ReadPatternRow
ApplyEffects:
        LEA Channel0,A6
        TST.B 3(A6)
        BEQ.S EffectChannel1
        MOVEA.L #$00dff0a0,A5
        BSR.S ChannelEffects
EffectChannel1:
        LEA Channel1,A6
        TST.B 3(A6)
        BEQ.S EffectChannel2
        MOVEA.L #$00dff0b0,A5
        BSR.S ChannelEffects
EffectChannel2:
        LEA Channel2,A6
        TST.B 3(A6)
        BEQ.S EffectChannel3
        MOVEA.L #$00dff0c0,A5
        BSR.S ChannelEffects
EffectChannel3:
        LEA Channel3,A6
        TST.B 3(A6)
        BEQ.S EffectsReturn
        MOVEA.L #$00dff0d0,A5
        BSR.S ChannelEffects
EffectsReturn:
        BRA.W MusicTickReturn
ChannelEffects:
        TST.W 24(A6)
        BEQ.S DecodeEffect
        CLR.W D0
        MOVE.B 25(A6),D0
        LSR.B #4,D0
        TST.B D0
        BEQ.S StoredVolumeDown
        BSR.W IncreaseVolume
        BRA.S DecodeEffect
StoredVolumeDown:
        CLR.W D0
        MOVE.B 25(A6),D0
        BSR.W ClampVolumeDown
DecodeEffect:
        MOVE.B 2(A6),D0
        ANDI.B #$0f,D0
        TST.B D0
        BEQ.W ArpeggioTick
        CMP.B #$03,D0
        BEQ.W ArpeggioTick
        CMP.B #$04,D0
        BEQ.W ArpeggioTick
        CMP.B #$05,D0
        BEQ.W ArpeggioTick
        CMP.B #$01,D0
        BEQ.S PeriodSlideUp
        CMP.B #$06,D0
        BEQ.S PeriodSlideUp
        CMP.B #$07,D0
        BEQ.S PeriodSlideUp
        CMP.B #$08,D0
        BEQ.S PeriodSlideUp
        CMP.B #$02,D0
        BEQ.S PeriodSlideDown
        CMP.B #$09,D0
        BEQ.S PeriodSlideDown
        CMP.B #$0a,D0
        BEQ.S PeriodSlideDown
        CMP.B #$0b,D0
        BEQ.S PeriodSlideDown
        CMP.B #$0d,D0
        BEQ.S VolumeSlide
        RTS
PeriodSlideUp:
        CLR.W D0
        MOVE.B 3(A6),D0
        SUB.W D0,22(A6)
        CMPI.W #$0071,22(A6)
        BPL.S WritePeriodUp
        MOVE.W #$0071,22(A6)
WritePeriodUp:
        MOVE.W 22(A6),6(A5)
        RTS
PeriodSlideDown:
        CLR.W D0
        MOVE.B 3(A6),D0
        ADD.W D0,22(A6)
        CMPI.W #$0358,22(A6)
        BMI.S WritePeriodDown
        MOVE.W #$0358,22(A6)
WritePeriodDown:
        MOVE.W 22(A6),6(A5)
        RTS
VolumeSlide:
        CLR.W D0
        MOVE.B 3(A6),D0
        LSR.B #4,D0
        TST.B D0
        BEQ.S DecreaseVolume
IncreaseVolume:
        ADD.W D0,18(A6)
        CMPI.W #$0040,18(A6)
        BMI.S WriteVolumeUp
        MOVE.W #$0040,18(A6)
WriteVolumeUp:
        MOVE.W 18(A6),8(A5)
        RTS
DecreaseVolume:
        CLR.W D0
        MOVE.B 3(A6),D0
ClampVolumeDown:
        ANDI.B #$0f,D0
        SUB.W D0,18(A6)
        BPL.S WriteVolumeDown
        CLR.W 18(A6)
WriteVolumeDown:
        MOVE.W 18(A6),8(A5)
        RTS
ArpeggioTick:
        CMPI.L #$00000001,ReplayTickCounter
        BEQ.S ArpeggioHigh
        CMPI.L #$00000002,ReplayTickCounter
        BEQ.S ArpeggioLow
        CMPI.L #$00000003,ReplayTickCounter
        BEQ.S ArpeggioBase
        CMPI.L #$00000004,ReplayTickCounter
        BEQ.S ArpeggioHigh
        CMPI.L #$00000005,ReplayTickCounter
        BEQ.S ArpeggioLow
        RTS
ArpeggioHigh:
        CLR.L D0
        MOVE.B 3(A6),D0
        LSR.B #4,D0
        BRA.S FindArpeggioPeriod
ArpeggioLow:
        CLR.L D0
        MOVE.B 3(A6),D0
        ANDI.B #$0f,D0
        BRA.S FindArpeggioPeriod
ArpeggioBase:
        MOVE.W 16(A6),D2
        BRA.S WriteArpeggioPeriod
FindArpeggioPeriod:
        LSL.W #1,D0
        CLR.L D1
        MOVE.W 16(A6),D1
        LEA PeriodTable,A0
SearchPeriod:
        MOVE.W 0(A0,D0.W),D2
        CMP.W (A0),D1
        BEQ.S WriteArpeggioPeriod
        ADDQ.L #2,A0
        BRA.S SearchPeriod
WriteArpeggioPeriod:
        MOVE.W D2,6(A5)
        RTS
ReadPatternRow:
        LEA MusicScore,A0
        MOVEA.L A0,A3
        ADDA.L #$0000000c,A3
        MOVEA.L A0,A2
        ADDA.L #$000001d8,A2
        ADDA.L #$00000258,A0
        MOVE.L SongPosition,D0
        CLR.L D1
        MOVE.B 0(A2,D0.W),D1
        MULU #$0400,D1
        ADD.L PatternOffset,D1
        MOVE.L D1,CurrentRowOffset
        CLR.W PendingDMA
        MOVEA.L #$00dff0a0,A5
        LEA Channel0,A6
        BSR.W PlayChannel
        MOVEA.L #$00dff0b0,A5
        LEA Channel1,A6
        BSR.W PlayChannel
        MOVEA.L #$00dff0c0,A5
        LEA Channel2,A6
        BSR.W PlayChannel
        MOVEA.L #$00dff0d0,A5
        LEA Channel3,A6
        BSR.W PlayChannel
        MOVE.L #$000001f4,D0
WaitSampleRestart:
        DBF D0,WaitSampleRestart
        MOVE.L #$00008000,D0
        ADD.W PendingDMA,D0
        MOVE.W D0,DMACON
        MOVEA.L #Channel3,A6
        CMPI.W #$0001,14(A6)
        BNE.S SetChannel2Loop
        MOVE.L 10(A6),AUD3LCH
        MOVE.W #$0001,AUD3LEN
SetChannel2Loop:
        MOVEA.L #Channel2,A6
        CMPI.W #$0001,14(A6)
        BNE.S SetChannel1Loop
        MOVE.L 10(A6),AUD2LCH
        MOVE.W #$0001,AUD2LEN
SetChannel1Loop:
        MOVEA.L #Channel1,A6
        CMPI.W #$0001,14(A6)
        BNE.S SetChannel0Loop
        MOVE.L 10(A6),AUD1LCH
        MOVE.W #$0001,AUD1LEN
SetChannel0Loop:
        MOVEA.L #Channel0,A6
        CMPI.W #$0001,14(A6)
        BNE.S AdvanceRow
        MOVE.L 10(A6),AUD0LCH
        MOVE.W #$0001,AUD0LEN
AdvanceRow:
; Hidden display-alert pointer was used only by the omitted easter egg.
        MOVE.L PatternOffset,D0
AdvancePatternOffset:
        NOP ; original self-modified stack push replaced by a normal return
        ADDI.L #$00000010,D0
        MOVE.L D0,PatternOffset
        CMP.L #$00000400,D0
        BNE.S MusicTickReturn
        CLR.L PatternOffset
        ADDQ.L #1,SongPosition
        CLR.L D0
        MOVE.W SongLengthWord,D0
        MOVE.L SongPosition,D1
        CMP.L D0,D1
        BNE.S MusicTickReturn
        CLR.L SongPosition
MusicTickReturn:
        RTS
PlayChannel:
        MOVE.L 0(A0,D1.W),(A6)
        ADDQ.L #4,D1
        CLR.L D2
        MOVE.B 2(A6),D2
        ANDI.B #$f0,D2
        LSR.B #4,D2
        TST.B D2
        BEQ.S TriggerNote
        CLR.L D3
        LEA InstrumentPointers,A1
        MOVE.L D2,D4
        MULU #$0004,D2
        MULU #$001e,D4
        MOVE.L 0(A1,D2.W),4(A6)
        MOVE.W 0(A3,D4.W),8(A6)
        MOVE.W 2(A3,D4.W),18(A6)
        MOVE.W 4(A3,D4.W),D3
        TST.W D3
        BEQ.S NoRepeatOffset
        MOVE.L 4(A6),D2
        ADD.L D3,D2
        MOVE.L D2,4(A6)
        MOVE.L D2,10(A6)
        MOVE.W 6(A3,D4.W),8(A6)
        MOVE.W 6(A3,D4.W),14(A6)
        MOVE.W 18(A6),8(A5)
        BRA.S TriggerNote
NoRepeatOffset:
        MOVE.L 4(A6),D2
        ADD.L D3,D2
        MOVE.L D2,10(A6)
        MOVE.W 6(A3,D4.W),14(A6)
        MOVE.W 18(A6),8(A5)
TriggerNote:
        TST.W (A6)
        BEQ.S ResetModulation
        MOVE.W (A6),16(A6)
        MOVE.W 20(A6),DMACON
        MOVE.L 4(A6),(A5)
        MOVE.W 8(A6),4(A5)
        MOVE.W (A6),6(A5)
        MOVE.W 20(A6),D0
        OR.W D0,PendingDMA
ResetModulation:
        MOVE.W 20(A6),D0
        LSL.W #4,D0
        ADD.W 20(A6),D0
        MOVE.W D0,ADKCON
        TST.W (A6)
        BEQ.S ReadEffectKind
        MOVE.W (A6),22(A6)
ReadEffectKind:
        MOVE.B 2(A6),D0
        ANDI.B #$0f,D0
        CMP.B #$0e,D0
        BEQ.S StoreVolumeEffect
        CMP.B #$0f,D0
        BNE.S ClearStoredVolume
        MOVE.W 2(A6),D0
        ANDI.L #$0000000f,D0
        MOVE.L D0,ReplaySpeed
        RTS
StoreVolumeEffect:
        MOVE.W 2(A6),24(A6)
        RTS
ClearStoredVolume:
        TST.B 3(A6)
        BNE.S ApplyModulationOrVolume
        CLR.W 24(A6)
ApplyModulationOrVolume:
        CMP.B #$03,D0
        BEQ.S EnableVolumeModulation
        CMP.B #$06,D0
        BEQ.S EnableVolumeModulation
        CMP.B #$09,D0
        BEQ.S EnableVolumeModulation
        CMP.B #$04,D0
        BEQ.S EnablePeriodModulation
        CMP.B #$07,D0
        BEQ.S EnablePeriodModulation
        CMP.B #$0a,D0
        BEQ.S EnablePeriodModulation
        CMP.B #$05,D0
        BEQ.S EnableBothModulation
        CMP.B #$08,D0
        BEQ.S EnableBothModulation
        CMP.B #$0b,D0
        BEQ.S EnableBothModulation
        CMP.B #$0c,D0
        BNE.S ChannelReturn
        MOVE.B 3(A6),8(A5)
ChannelReturn:
        RTS
EnableVolumeModulation:
        MOVE.W 20(A6),D0
        BRA.S WriteModulation
EnablePeriodModulation:
        MOVE.W 20(A6),D0
        LSL.W #4,D0
        BRA.S WriteModulation
EnableBothModulation:
        MOVE.W 20(A6),D0
        LSL.W #4,D0
        ADD.W 20(A6),D0
WriteModulation:
        ADDI.W #$8000,D0
        MOVE.W D0,ADKCON
        RTS

MusicStop:
        clr.w AUD0VOL
        clr.w AUD1VOL
        clr.w AUD2VOL
        clr.w AUD3VOL
        move.w #$000f,DMACON
        rts

        section ReplayState,data
ReplayData:
Channel0 equ ReplayData+$0
Channel1 equ ReplayData+$1a
Channel2 equ ReplayData+$34
Channel3 equ ReplayData+$4e
PatternOffset equ ReplayData+$68
SongPosition equ ReplayData+$6c
ReplayTickCounter equ ReplayData+$70
ReplaySpeed equ ReplayData+$74
CurrentRowOffset equ ReplayData+$78
InstrumentPointers equ ReplayData+$7c
Instrument1 equ ReplayData+$80
Instrument2 equ ReplayData+$84
Instrument3 equ ReplayData+$88
Instrument4 equ ReplayData+$8c
Instrument5 equ ReplayData+$90
Instrument6 equ ReplayData+$94
Instrument7 equ ReplayData+$98
Instrument8 equ ReplayData+$9c
Instrument9 equ ReplayData+$a0
Instrument10 equ ReplayData+$a4
Instrument11 equ ReplayData+$a8
Instrument12 equ ReplayData+$ac
Instrument13 equ ReplayData+$b0
Instrument14 equ ReplayData+$b4
Instrument15 equ ReplayData+$b8
SongLengthWord equ ReplayData+$bc
PendingDMA equ ReplayData+$c0
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0001,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0002
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0000,$0004,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0008,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0006,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
        dc.w $0000

PeriodTable:
        dc.w $0358,$0328,$02fa,$02d0,$02a6,$0280,$025c,$023a
        dc.w $021a,$01fc,$01e0,$01c5,$01ac,$0194,$017d,$0168
        dc.w $0153,$0140,$012e,$011d,$010d,$00fe,$00f0,$00e2
        dc.w $00d6,$00ca,$00be,$00b4,$00aa,$00a0,$0097,$008f
        dc.w $0087,$007f,$0078,$0071

MusicScore: incbin "assets/audio/ms3-score.bin"
        even
        section ReplaySamples,data_c
MusicSamples: incbin "assets/audio/ms3-samples.s8"
        dc.l 0 ; silent dummy sample at the original 12th instrument offset
        even
