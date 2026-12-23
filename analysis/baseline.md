# Vampire's Empire — original analysis and restoration

## Static decoding

The original has two HUNKs: the SABB packed CODE hunk (73,824 bytes) and 4-byte BSS. Decoded image: 241,664 bytes, loaded at $3f000–$79fff, entry $5d000. The original backwards bitstream decoder's XOR checksum is zero.

- Original SHA-256: `f72b702fe2b8a1d00024376e99ca3c175bae226f3d500518ac4603d53bd3fc11`
- Payload SHA-256: `a75349fd0faaa113675724ac551c9a7e2793c699f7a113f3c3b53429757eecb8`
- Repeat the extraction with `python3 tools/decode-sabb.py`; writes only under `analysis/generated/sabb/`.
- Original scrolltext dates the release 19 March 1988 and explicitly credits Fenzie for intro code and The Black Adder for music.

## Memory map

| Original address | Purpose |
| --- | --- |
| $3f000 | Soundtracker 15-instrument header and patterns |
| $42000–$5180b | 63,500 bytes signed 8-bit instruments |
| $55000 | Runtime Copperlist |
| $58000 | Active scroll text, 607 bytes then FF |
| $5d000 | Intro entry, Forbid/Permit; initialises graphics and owns fixed RAM |
| $5d0f2 | Original level-3 handler (music, scroller, wave, sprites) |
| $5d11e–$5d1b1 | Scroll fine-shift curves a–e |
| $5d260–$5d35b | Copperlist templates |
| $5d376 | Generate 29 scroller rasterline records |
| $5d410 | Insert next glyph, including in-band scroll commands |
| $5d540 | Multiple one-pixel Blitter shifts; two planes |
| $5d5ee | Propagate scroll-wave values downward one raster row per frame |
| $5d6b0 | 60 per-glyph widths, range 17–31 pixels |
| $5d6f4–$5d902 | Eight sprites, two Y updates and one X update per frame |
| $5d906 | Randomized logo dissolve via CIA-A timer B |
| $5d9a8 | Generate 190-line Copper gradient |
| $5da36–$5dfd5 | Soundtracker V2-era replay |
| $5dfd6–$5e097 | Replay state and instrument pointers |
| $5e098 | Hidden keyboard/joystick-triggered blocking system alert; omitted from Refined |
| $5e114 | 36-note period table |
| $60000–$63fff | Logo artwork, byte-identical to Joe Blade Intro |
| $66000–$69fff | Runtime logo image |
| $6a000–$6d47f | 2-plane scroll font (13,440 bytes) |
| $70000/$70600 | Mutable scroll planes; display pointers 48 bytes earlier |
| $79000–$7923f | Eight 72-byte sprite records |

The original scroll plane width is 50 bytes per row including Blitter area; each two-plane glyph is 32×28. Blit count $0799 = 30 rows × 25 words, f9f0 shifts one pixel left with destination two bytes before source. Both modulo words were set to $0001 (hardware ignores low bit). The original Copperlist BPLMOD=4 and pointers start 48 bytes before each scroll plane. Refined retains that geometry with contiguous, guarded CHIP storage.

## Scroll speed and wave commands

The original starts at 3 one-pixel Blitter shifts per frame. `<` increments speed, `>` decrements speed (limits 1–13); `a`–`e` select the five wave curves. Commands are consumed as glyph boundaries are reached, not printed. The initial text and width counter produce the following exact transition schedule from the original text (frame counts relative to first effect tick):

| Frame | Text offset | Speed after command |
| ---: | ---: | ---: |
| 3 | 0,1 | 4,5 |
| 420 | 86 | 4 |
| 872 | 157,158 | 5,6 |
| 1088 | 210 | 5 |
| 1787 | 343,344 | 4,3 |
| 2306 | 403,404 | 4,5 |
| 2537 | 452 | 6 |
| 3033 | 569 | 7 |
| 3080 | 584–587 | 6,5,4,3 |

The first full text ends at frame 3212 (64.24 PAL seconds). Thus the historical text intentionally varies between 3 and 7 pixels per frame. A raw edit may use the wider original limits, but 1–13 is not a promise that every edited scroll speed will fit every machine's CPU/DMA budget.

## Music

The recovered 15-instrument module is named ms3. Order table gives 24 entries and nine patterns; eleven instruments have nonzero sample lengths (63,500 bytes total). Original period table, six-tick default, Paula register programming, arpeggio code, sample-start clearing and DMA restart delay are preserved in relocated assembly. The original Soundtracker code patched an instruction to chain into a hidden keyboard/joystick-triggered system alert loop. Refined omits that side-effect and returns normally without changing music logic.

## Runtime verification

- A500 KS1.3 PAL 512 KiB Chip: original capture at 30 s matched Refined frame 8 from a capture starting 26.3 s (all 386,640 pixels). A separate 40-frame sequence aligned one frame offset produced 39 consecutive pixel-identical frames.
- Original and Refined 50-frame dumps around first speed decrease (24.5 / 20.955 s) and second speed increase (33.5 / 29.955 s): all 100 frame pairs are pixel-identical, including scroll and all sprite movements.
- A500 original ADF vs Refined ADF audio: 13 half-second windows 17–29 s original have correlation 0.945–0.997 at fixed lag approximately 3.54519 s. No sample-exact output claim.
- A500 direct boot left click at 20 s returned status 0 at 20.141 s.
- A1000 KS1.2 PAL 512 KiB Chip: boot disk swapped at 40 s, image at 85 s shows intact display; audio windows vs A500 correlation 0.865–0.994 at ~36.82 s offset, preserving cadence. Another run clicked left at 85 s and screenshot at 90 s showed DOS 1.2 prompt.
- A500 100 s capture confirms the scroll has wrapped and continues.

- All 27 automated project/decoding tests pass. A standalone vasm/vlink build from only src/ and assets/ completed successfully.
