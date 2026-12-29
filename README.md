# Vampire's Empire Trainer Intro

**The Young Ones · Fenzie · 19 March 1988**

A restoration of the standalone Amiga intro for the Vampire's Empire trainer release. This repository preserves the intro, not the commercial game or its trainer implementation.

![Refined version running in Copperline](assets/preview/refined-a500.png)

## Historical Background

The original active scrolltext gives the release date as **19 March 1988**, credits me (Fenzie) for the intro code and The Black Adder for music, and credits Roach and The Young Ones for the trainer version. It also names Unit A in connection with the earlier game crack. [Janeway's Fenzie entry](https://janeway.exotica.org.uk/author.php?id=5806) dates the production to March 1988.

The scroller advertises The Young Ones' demo contest and refers readers to the group's Music Mix. This establishes that a Music Mix had already appeared by 19 March.

## Original and Refined

- **Original:** unchanged archived `original/TYO-TrVampiresEmpire`, a SABB-packed Amiga HUNK executable.
- **Refined:** readable, relocatable Motorola 68000 source, producing `build/TYO-TrVampiresEmpire-2026` and a bootable ADF.

The historical bitmap, sprites, font, scroll effects, credits and original music are retained. The refined program does not need the runtime packer or fixed historical RAM locations.

## The Original Production

The intro reveals a large The Young Ones logo using a randomized dissolve. Its generated Copperlist produces two repeating 14-step gradients over 190 raster lines. Eight hardware sprites form **T.Y.O-88**, moving independently in both directions. The bottom scroller uses a two-plane 32×28 font, a one-pixel Blitter shift and per-rasterline BPLCON1 changes across 29 raster lines to produce the wave distortion. Soundtracker music accompanies the display.

The scroll speed is deliberately variable: the original scroller increases or decreases the number of one-pixel shifts per PAL frame using in-band control commands. The letter commands select five different horizontal wave sequences. Left click returns to AmigaDOS.

## Technical Challenges

The original SABB loader expands 241,664 bytes to fixed Chip RAM addresses $3f000–$79fff, entering at $5d000. It uses absolute pointers for the source and working graphics, Copperlist, sprites, replay routines, instruments and the scrolltext. It modifies the level-three interrupt vector and uses CIA-A timer B for the reveal effect.

See [analysis/baseline.md](analysis/baseline.md) for verified addresses, hashes, decoded module layout and original effect timing.

## Refined Implementation

- Graphics, sprites, Copperlist, scroller and replay use relocatable symbols rather than absolute RAM locations.
- AmigaDOS HUNK CHIP sections allocate DMA-visible buffers and sample data.
- The display is acquired and restored with graphics.library, opened dynamically. The Blitter is explicitly owned, waited on and released.
- Audio is reserved through audio.device; occupied channels are not preempted. Owned DMA, interrupt and modulation settings are restored on exit.
- The original replay and effect code runs once per PAL VBlank instead of replacing the interrupt vector.
- The original reveal geometry is retained with a private LFSR rather than changing the system CIA timer. Startup duration and exact random pixels are not claimed identical.
- The replay's self-modifying branch to a hidden blocking system alert has been replaced by a normal return; normal music and intro behaviour are unchanged.
- The original editable scrolltext retains its historical in-band speed/wave commands.

## Recovered Assets

[Logo preview](assets/preview/tyo-logo.png) · [Scroll font preview](assets/preview/scroll-font.png) · [Sprite sheet](assets/preview/tyo-sprites.png)

The two-plane 320×186 logo artwork is byte-identical to Joe Blade Intro, for which I can confirm that Lorien created the graphics. The Vampire's Empire scroll font is a distinct 60-glyph, 32×28 variant; its individual graphic credit and the sprite artist are not independently confirmed.

## Music

The recovered Soundtracker module is named **ms3**, with 15 instrument slots (11 populated), 24 order entries and nine patterns. The original Soundtracker V2-era replay is reconstructed as readable, relocated assembler, including its note restart, period/volume effects and six-tick default timing.

- [Soundtracker module](assets/preview/ms3.mod)
- [Recorded playback excerpt](assets/preview/ms3-excerpt.wav)

The original scroll credits the music to **The Black Adder**.

## Build & Run

The common VS Code configuration applies. Configure `amiga.baseDir` and the installed tools/emulators as for the other restorations.

- **Cmd+Shift+B** builds Refined with vasm and vlink.
- **Amiga: ADF Refined** builds a bootable disk.
- **Amiga: ADF Original** wraps the unchanged archive in a bootable disk.
- Choose **CL 1.3** for direct execution, or its ADF variant to boot from disk.
- For A1000, load the Kickstart disk and swap to the demo ADF at the Workbench disk prompt.

Refined does not require the original archive, the private template repository or an unpacker at build time.

## Compatibility & Validation

| Configuration | Result |
| --- | --- |
| A500, Kickstart 1.3, PAL, 512 KB Chip | Logo, scroller, sprite movement, music and direct left-click exit verified |
| A1000, Kickstart 1.2, PAL, 512 KB Chip | ADF display and music verified; left click returns to DOS 1.2 |
| Later Kickstarts or physical hardware | Not yet tested |

The steady intro matched the original pixel-for-pixel over 39 consecutive aligned frames and two separate 50-frame sequences spanning scroll-speed changes. The first scroll loop takes approximately 64 seconds. The A500 music recording correlates closely with the original at a fixed phase offset, and the A1000 recording has the same cadence. All 27 tests pass; standalone source/assets build succeeds.

## Original Scrolltext

The historical text announces the trainer release, explains the group's demo contest and greets other groups. The exact build text is [assets/scrolltext.txt](assets/scrolltext.txt); the formatted [reading copy](docs/original-scrolltext.txt) has control commands removed and omits the historical personal phone number.

The original scroller consumes `<` to increase and `>` to decrease speed, and lowercase `a`–`e` to select wave shapes. Other supported characters use the original uppercase font encoding. The historical text uses 3–7 pixels per PAL frame; the implementation retains the original speed limits of 1–13. Changes in speed are intentional.

## Preservation & Checksums

The 73,884-byte original remains unchanged, SHA-256 `f72b702fe2b8a1d00024376e99ca3c175bae226f3d500518ac4603d53bd3fc11`. Original graphics, music and other historical material remain credited to their respective creators.

## Original Credits

- **Intro code:** Mr Magoo / Fenzie (Robert Palmqvist), The Young Ones.
- **Music:** The Black Adder (Mårten Sundling), as credited by the original.
- **Logo graphics:** Lorien (Petrus Kärkkäinen), identical to the Joe Blade artwork, whose attribution I can confirm.
- **Trainer release:** Roach and The Young Ones, as credited in the scrolltext.
- **Original game crack:** Unit A, as cited in the historical scrolltext, not part of this restoration.
- Thanks to the original demoscene contributors and those who preserved the binary.
