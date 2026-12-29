# Epson QX-11 / QC-11 GAVDP — Reverse Engineering Notes

> **Updated:** 2026-12-28 (color planes, color-mode zoom and scroll, D269, palette registers)  
> **Status:** based on repeatable real-hardware tests and QX-11 BIOS disassembly.
>
> When emulator behavior differs from the physical QX-11, **real hardware is the reference**.

## 1. Overview

The GAVDP is the custom Epson video gate-array used by the QX-11 / QC-11 display subsystem.

The most important result of the current reverse engineering is that the CPU does **not** see VRAM through one fixed layout. The same framebuffer can be exposed through two different CPU address organizations:

- **row-centric / scanline-major**
- **column-centric / byte-column-major**

The organization is selected by **bit 7 of the memory-mapped register at physical address `8D068h`**.

The display origin is controlled separately by `C462h` and `C663h`. Hardware magnification is controlled by `C261h`; the December 2026 tests demonstrate a movable magnified viewport.

The registers understood best are:

| Physical address | Current interpretation |
|---|---|
| `8D068h` | CPU VRAM organization + monitor/output profile |
| `8C462h` | horizontal display origin + Mode-7 200-line half selector |
| `8C663h` | vertical display origin |
| `8C261h` | independent horizontal/vertical hardware magnification |
| `8D269h` | colors used by combined writes + display blanking |

This document replaces earlier interpretations that described VRAM as permanently column-oriented, `C663` as a 25-row ring index, or `D068` as having a "bit 8 scroll mode".

---

## 1.1 Complete memory-mapped register map

All addresses below are byte-write locations in segment `8000h` (physical address = `80000h + offset`). The BIOS copies an 11-byte mode record into RAM at `0000:0808–0812` and uses an address table to program these locations. RAM shadows are not hardware readback.

| Offset | Physical | BIOS shadow | Function / evidence |
|---|---|---|---|
| `C060` | `8C060h` | `0808` | Base video-mode / page configuration. BIOS uses 11h, 31h, 35h; bit 5 correlates with 320/640-pixel mode families, bit 2 with 200/400-line mode families. Page-switch path writes 11h/B1h. Exact individual bit functions and interaction with C261 remain unresolved. |
| `C261` | `8C261h` | `0809` | Hardware magnification. Bits 3:2 select 1/2/4/8× horizontal; bits 1:0 give 1/2/2/4× vertical. Upper nibble unknown. Confirmed on real hardware in Mode 7 and in color Mode 2. See section 13. |
| `C462` | `8C462h` | `080A` | Horizontal source byte-column origin (bits 6:0); Mode-7 200-line half selection (bit 7). Confirmed, including with C261 magnification. Also selects the page in the 40-column modes. See section 7. |
| `C663` | `8C663h` | `080B` | Vertical source scanline origin (within the selected half in Mode 7). Confirmed, including line-by-line scrolling of a magnified color screen. See section 8. |
| `C864` | `8C864h` | `080F` | Palette: color 0 (low nibble) and color 1 (high nibble). Confirmed on real hardware in modes 2, 4 and 6. See section 12.3. |
| `CA65` | `8CA65h` | `0810` | Palette: colors 2 (low) and 3 (high). Same evidence as `C864`. |
| `CC66` | `8CC66h` | `0811` | Palette: colors 4 (low) and 5 (high). Same evidence as `C864`. |
| `CE67` | `8CE67h` | `0812` | Palette: colors 6 (low) and 7 (high). Same evidence as `C864`. |
| `D068` | `8D068h` | `080C` | CPU VRAM layout (bit 7); monitor profile (bits 2:0); bits 6:3 unknown. |
| `D269` | `8D269h` | `080D` | Bits 2:0 and 6:4: colors of the 1 and 0 bits in combined writes (confirmed). Bit 7: 1 = display blanked. Bit 3 not used by the BIOS. See section 12. |
| `D46A` | `8D46Ah` | `080E` | Unknown control; initialized to 77h in all eight base mode records. No isolated hardware decode. |

The registers occupy offsets that no visible pixel uses: their low byte (`60h`–`6Ah`) is beyond column 79 in the row layout, and their column number is beyond 79 in the column layout. The whole area above `C000h` is not register space, though. In the row layout, scanlines 192–199 are at `C000h`–`C74Fh`.

---

## 2. Common Pixel Packing

For the 640-pixel-wide modes:

```text
xbyte = x >> 3
mask  = 80h >> (x & 7)
```

Each byte represents eight horizontal pixels, MSB first.

What changes with `D068.7` is the relationship between `xbyte`, `y`, and the CPU-visible offset.

---

## 3. D068 — CPU VRAM Organization

### 3.1 Bit 7

Real-hardware testing establishes:

```text
D068.7 = 0 -> column-centric CPU VRAM organization
D068.7 = 1 -> row-centric CPU VRAM organization
```

The BIOS contains two complementary routines which do exactly this.

Conceptually:

```text
ROW routine:
    load row-oriented segment table
    profile |= 80h
    D068 = profile

COLUMN routine:
    load column-oriented segment table
    profile &= 7Fh
    D068 = profile
```

The state is persistent. The BIOS does not automatically restore one universal "default" after every service.

A useful way to describe the BIOS behavior is:

```text
mode set / pixels / clears / scrolling -> row-centric
characters / software cursor           -> column-centric
```

### 3.2 Row-centric formula

With `D068.7 = 1`:

```text
offset = y * 0100h + xbyte
```

Bytes across a scanline are consecutive.

This is naturally efficient for:

- horizontal lines
- scanline fills
- rectangular clears
- horizontal spans
- row-oriented bitmap transfers

### 3.3 Column-centric formula

With `D068.7 = 0`:

```text
offset = xbyte * 0200h + y
```

for a 200-line half.

This is naturally efficient for:

- character glyph rendering
- vertical stems and lines
- byte-column-oriented sprites
- the BIOS software cursor

---

## 4. D068 Lower Bits — Monitor / Output Profile

The BIOS does not use only bit 7.

During mode setup it derives the lower profile from the monitor DIP-switch configuration.

The four values used by the BIOS are:

```text
DIP index 00 -> 05h
DIP index 01 -> 02h
DIP index 10 -> 07h
DIP index 11 -> 03h
```

The monochrome configuration uses:

```text
02h
```

The other three values correspond to the three color/output configurations selected by the monitor DIP switches.

Current safe interpretation:

| D068 bits | Meaning |
|---|---|
| bit 7 | CPU VRAM organization |
| bits 6..3 | not set by the BIOS paths analyzed so far; unknown/reserved |
| bits 2..0 | monitor/output profile |

The individual electrical meaning of bits 0..2 is **not yet fully decoded**.

Software should preserve the lower profile bits when changing only the VRAM organization:

```text
row state    = current_profile | 80h
column state = current_profile & 7Fh
```

For the monochrome profile:

```text
column = 02h
row    = 82h
```

---

## 5. Mode 7 — 640×400 Monochrome

Mode 7 uses two physical 200-line halves.

The CPU segment alias for the lower half changes with `D068.7`.

### 5.1 Column-centric Mode 7

With:

```text
D068.7 = 0
```

the hardware-confirmed mapping is:

```text
Y = 0..199
    segment = 8000h
    offset  = (X >> 3) * 0200h + Y

Y = 200..399
    segment = 8010h
    offset  = (X >> 3) * 0200h + (Y - 200)

mask = 80h >> (X & 7)
```

### 5.2 Row-centric Mode 7

With:

```text
D068.7 = 1
```

the mapping is:

```text
Y = 0..199
    segment = 8000h
    offset  = Y * 0100h + (X >> 3)

Y = 200..399
    segment = 9000h
    offset  = (Y - 200) * 0100h + (X >> 3)

mask = 80h >> (X & 7)
```

Important:

```text
upper half remains 8000h
lower half:
    column view -> 8010h
    row view    -> 9000h
```

The `9000h` lower-half behavior in the row-oriented state has been observed on real hardware and is also consistent with the BIOS Mode-7 pixel path.

### 5.3 Mode-7 summary

| `D068.7` | CPU organization | Y=0..199 | Y=200..399 |
|---|---|---:|---:|
| `0` | column-centric | `8000h` | `8010h` |
| `1` | row-centric | `8000h` | `9000h` |

---

## 6. Modes 0–6 — Three Color Planes

### 6.0 One format for every mode

Modes 0–6 all use the same framebuffer: three one-bit planes of 80 bytes × 200 lines, 48,000 bytes in total. Modes 4 and 5 are not packed two bits per pixel as on a CGA. In every mode except 7, the BIOS pixel services read and write all three planes.

```text
color = blue | (green << 1) | (red << 2)        IBM order, 0..7
```

The segment that reaches each plane depends on `D068.7`:

| Plane | Color bit | Column layout (`D068.7 = 0`) | Row layout (`D068.7 = 1`) |
|---|---:|---|---|
| Blue | 0 | `8000h` | `8000h` |
| Green | 1 | `8010h` | `9000h` |
| Red | 2 | `9000h` | `8008h` |
| All three, combined write | — | `9010h` | `9008h` |

```text
column layout:  offset = (X >> 3) * 0200h + Y
row layout:     offset = Y * 0100h + (X >> 3)
mask = 80h >> (X & 7)
```

Green and red change places between the layouts: `9000h` is green in the row layout and red in the column layout. Software that switches `D068.7` has to switch its segment table too.

The column planes were measured on a real QX-11 with `PLANES.COM` on 2026-12-28 by writing each plane and reading it back. Both layouts match the tables the BIOS copies to RAM:

| ROM (`F107h`) | RAM | Contents |
|---|---|---|
| `484Fh` | `0000:0813` | row segments: `9000 8008 8000`, combined `9008` |
| `4857h` | `0000:081B` | column segments: `8010 9000 8000`, combined `9010` |
| `4871h` | `0000:0835` | color bit of each plane above: `02 04 01` (green, red, blue) |

As address bits, with `a` = physical address − `80000h`:

| `a` bit 16 | Column layout, `a` bit 8 | Plane | Row layout, `a` bit 7 | Plane |
|---:|---:|---|---:|---|
| 0 | 0 | blue | 0 | blue |
| 0 | 1 | green | 1 | red |
| 1 | 0 | red | 0 | green |
| 1 | 1 | combined | 1 | combined |

What the modes change:

| Mode | Display | Byte columns used |
|---|---|---|
| 0, 1 | 40×25 text on 320×200 | 40 per page, two pages |
| 2, 3 | 80×25 text on 640×200 | 80 |
| 4, 5 | 320×200, four colors | 40 per page, two pages |
| 6 | 640×200, white on black | 80 |

Text is not a hardware mode. The BIOS draws each character into the planes.

Mode 6 is especially useful for direct monochrome software because the combined write apertures were identified there first.

### 6.1 Column-centric Mode 6

```text
D068.7 = 0

offset = (X >> 3) * 0200h + Y
mask   = 80h >> (X & 7)
```

A real-hardware test confirmed the combined/broadcast write aperture:

```text
9010h
```

Writing the test image through `9010h` produced the complete visible monochrome result.

### 6.2 Row-centric Mode 6

```text
D068.7 = 1

offset = Y * 0100h + (X >> 3)
mask   = 80h >> (X & 7)
```

The planes are `8000h` (blue), `8008h` (red) and `9000h` (green). The combined aperture is `9008h`.

### 6.3 Combined-aperture caution

The combined apertures are **write paths**. One byte written there sets all three planes, using the colors held in `D269` (section 12.1).

Do not assume that reads from `9010h` or `9008h` return the same value as an ordinary framebuffer plane until that behavior is separately verified.

For read/modify/write operations, use a known readable aperture, modify the byte in the CPU, then write the result through the combined aperture if desired.

---

## 7. C462 — Horizontal Origin and Mode-7 Half Select

`C462` is a display-origin register. It is independent of the CPU VRAM organization selected by `D068`.

### 7.1 Bits 0..6 — horizontal origin

Real-hardware testing establishes:

```text
C462[6:0] = horizontal byte-column origin
```

One increment corresponds to one byte column:

```text
1 step = 8 pixels
```

Increasing the value moves the displayed image left, with circular wrap behavior.

### 7.2 Bit 7 — Mode-7 200-line half selector

In Mode 7:

```text
C462.7 = 0 -> upper 200-line half is displayed first
C462.7 = 1 -> lower 200-line half is displayed first
```

Therefore:

```text
C462 = 00h:
    upper half
    lower half

C462 = 80h:
    lower half
    upper half
```

This half swap is confirmed on real hardware.

The BIOS also explicitly uses `C462.7` this way when a Mode-7 logical vertical origin crosses the 200-line boundary.

### 7.3 Pages in the 320-pixel modes

Modes 0, 1, 4 and 5 show 40 of the 80 byte columns, so VRAM holds two pages side by side. The BIOS page switch writes:

```text
page 0:  byte columns  0-39    C462 = 00h    C060 = 11h
page 1:  byte columns 40-79    C462 = 28h    C060 = B1h
```

The same works in Mode 2 with `C261 = 04h`. `HALLEY.EXE` keeps its title screen in columns 40–79 and the game in columns 0–39, and changes between them by writing only `C462` (`C060` stays at `31h`).

---

## 8. C663 — Vertical Display Origin

Real-hardware testing establishes:

```text
1 C663 step = 1 scanline
```

Increasing `C663` moves the displayed image upward.

For Mode 7 the BIOS represents a logical 0..399 vertical origin as:

```text
if origin < 200:
    C462.7 = 0
    C663   = origin
else:
    C462.7 = 1
    C663   = origin - 200
```

Examples:

```text
origin   0 -> C462.7=0, C663=00h
origin 199 -> C462.7=0, C663=C7h
origin 200 -> C462.7=1, C663=00h
origin 399 -> C462.7=1, C663=C7h
```

Thus the 400-line Mode-7 vertical origin is split between:

```text
C462.7 = which 200-line half is first
C663   = line offset inside that half
```

### 8.1 Modes 0–6

The color modes have 200 lines, so `C663` alone is the vertical origin and `C462.7` is not used:

```text
source_y = (C663 + screen_y) mod 200
```

The BIOS scrolls text in these modes by moving `C663` by one character row and clearing the row that comes into view.

On real hardware in Mode 2, `C663` was changed on every frame at 50 frames per second, both unmagnified (0–3) and with 2× magnification (0–100). The picture scrolled one line at a time without redrawing anything. Example: `PCOLOR2.EXE`, key `V`.

---

## 9. CPU VRAM Organization vs Display Origin

These are separate mechanisms.

```text
D068
    controls how the CPU addresses VRAM

C462 / C663
    control which part of the framebuffer is displayed
```

Changing `D068` changes the CPU's address interpretation.

Changing `C462` or `C663` changes the display origin without copying framebuffer contents.

A useful high-level model is:

```text
                         QX-11 GAVDP
                              |
              +---------------+---------------+
              |                               |
        CPU VRAM VIEW                    DISPLAY ORIGIN
              |                               |
            D068                         C462 + C663
              |                               |
      bit7 selects layout            C462[6:0] horizontal
         /             \              C462[7]  half select
      ROW            COLUMN           C663     vertical
```

---

## 10. BIOS Use of the Two Organizations

The BIOS deliberately selects the organization appropriate to the operation.

### 10.1 Mode initialization

The common `INT 10h / AH=00h` mode-set path eventually selects the row-oriented state.

Therefore after a BIOS mode set, for the mode actually established:

```text
D068.7 = 1
```

This applies to the shared setup path for BIOS modes 0..7. A requested mode can be redirected depending on the monitor configuration, but the final mode is initialized row-centric.

### 10.2 Pixel services

The BIOS pixel services:

```text
INT 10h AH=0Ch -> Write Pixel
INT 10h AH=0Dh -> Read Pixel
```

use the common pixel-address preparation path which selects row-centric organization first.

Therefore:

```text
BIOS pixel addressing = row-centric
```

### 10.3 Character output

The BIOS character paths explicitly select column-centric organization.

This includes:

```text
INT 10h AH=09h -> write character + attribute
INT 10h AH=0Ah -> write character
INT 10h AH=0Eh -> teletype output
```

The BIOS software cursor uses the same column-selection path.

Therefore:

```text
BIOS character rendering = column-centric
BIOS software cursor     = column-centric
```

### 10.4 Scroll / clear

The general BIOS scroll-window path selects the row-oriented state before its framebuffer work.

Mode initialization also clears framebuffer rows while row-centric organization is selected.

That is consistent with the row layout, where bytes across X are consecutive.

### 10.5 No universal persistent default

The selected organization remains active until another BIOS or application operation changes it.

For example:

```text
Set video mode
    -> row-centric

Print a character
    -> column-centric

Read/write a pixel
    -> row-centric
```

So the most precise statement is:

> **Row-centric is the BIOS mode-initialization and graphics-operation state. Column-centric is the BIOS character/cursor-rendering state.**

---

## 11. BIOS Software Cursor and D068

The QX-11 software cursor is relevant because its periodic redraw can change `D068`.

### 11.1 Cursor interference discovered on real hardware

During early row-oriented tests the image sometimes became a mixture of horizontal and vertical fragments.

The reason was:

```text
application:
    D068.7 = 1
    begin row-oriented drawing

INT 71h:
    BIOS cursor renderer runs
    BIOS selects column organization
    D068.7 = 0

application resumes:
    continues using row-oriented offsets
    hardware now interprets them as column-oriented offsets
```

This explains the characteristic distortion seen in the original tests.

### 11.2 BIOS video-busy flag

The BIOS uses an internal video-busy byte at:

```text
0000:089C
```

Bit 0 is used by BIOS video operations.

The periodic cursor service checks the busy state and skips cursor rendering while video work is active.

Real-hardware testing confirmed that setting this busy flag protects a row-oriented operation while interrupts remain enabled.

### 11.3 Disabling the BIOS cursor

The normal BIOS cursor-shape call:

```asm
mov ah,01h
mov cx,2000h
int 10h
```

places the cursor service into a disabled state.

BIOS analysis shows that the `INT 71h` cursor service then skips the cursor-renderer call.

Consequently:

- `INT 71h` still runs
- timer services still run
- the cursor renderer does not run
- cursor blink no longer forces `D068.7=0`

An application that permanently disables the BIOS cursor, avoids BIOS text rendering during an application-owned row operation, and explicitly manages `D068` does not need to use the BIOS busy flag solely to protect against cursor blink.

---

## 12. Colors: D269 and the Palette Registers

### 12.1 D269 — colors of a combined write

| Bits | Function |
|---|---|
| 2:0 | color of the `1` bits written through `9010h` / `9008h` |
| 3 | not used by the BIOS |
| 6:4 | color of the `0` bits |
| 7 | 1 = display blanked, 0 = display enabled |

Both colors use IBM order: blue 1, green 2, red 4. For each plane `p` (0 blue, 1 green, 2 red), one combined write stores:

```text
plane[p] = (D269 bit p       ? data      : 00h)
        OR (D269 bit (p + 4) ? NOT data  : 00h)
```

Example: `D269 = 16h` and data `F0h` give four yellow pixels followed by four blue ones.

```asm
mov ax,8000h
mov es,ax
mov byte ptr es:[0D269h],16h    ; 1 bits yellow, 0 bits blue
mov ax,9010h                    ; column layout
mov es,ax
mov byte ptr es:[di],0F0h
```

`D269` affects only combined writes. Writes to a single plane store the byte unchanged.

This is confirmed on real hardware. It is also how the BIOS colors text: it writes the character attribute `AND 77h` to `D269`, then draws the glyph through the combined aperture. An earlier version of this page treated the attribute-latch description as obsolete; for combined writes it is correct.

### 12.2 Clearing

With a zero in bits 6:4, writing `00h` through the combined aperture clears a byte in all three planes at once. This is the fastest way to erase in a color mode.

### 12.3 C864, CA65, CC66, CE67 — palette

These four registers hold eight nibbles, one for each color number:

| Register | Low nibble | High nibble |
|---|---|---|
| `C864` | color 0 | color 1 |
| `CA65` | color 2 | color 3 |
| `CC66` | color 4 | color 5 |
| `CE67` | color 6 | color 7 |

The color number is in IBM order. The value has red and green exchanged:

```text
value bit 0 = blue
value bit 1 = red
value bit 2 = green
```

The BIOS exchanges these two bits in the routine at physical address `F1DDBh` before it stores a palette value.

| Record | `C864 CA65 CC66 CE67` | Colors 0–7 appear as |
|---|---|---|
| Modes 0–3 and 7 | `10 54 32 76` | black, blue, green, cyan, red, magenta, yellow, white |
| Modes 4, 5 | `50 73 50 73` | black, cyan, magenta, white, then the same four again |
| Mode 6, and modes 0–6 with the monochrome setting | `70 77 77 77` | black, then white for all the others |

The last row comes from a second table (`F107:4AD0`) that replaces the values in the mode record.

In modes 4 and 5 the red plane therefore makes no difference, which leaves the four colors of the CGA palette. `INT 10h AH=0Bh` (modes 4 and 5) and `AH=10h` (any mode) change these registers.

**Tested on a real QX-11 on 2026-12-28** with `PALTEST.COM`. The program draws eight color bars once in mode 2 and then writes only these four registers:

| Mode | Registers | Result on screen |
|---|---|---|
| 2 | `10 54 32 76` | normal colors |
| 2 | `C864 = 11h` | black turns blue |
| 2 | `C864 = 12h` | black turns red |
| 2 | `C864 = 14h` | black turns green |
| 2 | `67 23 45 01` | all eight colors reversed |
| 2 | `50 73 50 73` | black, cyan, magenta, white, twice |
| 2 | `70 77 77 77` | black, then seven white bars |
| 2 | `10 54 77 77` | black, blue, green, cyan, then four white bars |
| 2 | colors 1–6 rotated in a loop | the bars change color continuously |
| 2 | `INT 10h AH=10h`, color 0 = 4 | black turns red |
| 4 | BIOS pixels in colors 1, 2, 3 | cyan, magenta, white; after `AH=0Bh` with `BX = 0100h`: green, red, yellow |
| 6 | BIOS pixels in colors 1, 2, 3 | all white |

This confirms the order of the nibbles, the exchanged red and green bits, and that a change appears on the picture already on the screen. VRAM does not change.

With `10 54 77 77`, every pixel set in the red plane looks white, whatever the blue and green planes contain. The red plane then works as a one-color layer over a four-color picture.

The BIOS palette calls write all four registers from the shadows at `0000:080F–0812`. A program that writes the registers directly loses its values at the next such call or mode set, unless it updates the shadows too.

`D46A` is `77h` in every mode record. Its function is unknown.

---

## 13. C261 — Hardware Magnification and Movable Viewport

**Confirmed on an export QX-11, 2026-12-13.** The June 1985 ASCII prototype report describes independent horizontal/vertical enlargement of any part of the screen; see the [archived translation](../magazine-scans/ascii_jun1985/QC11_Article/translation.en.md). The following real-hardware results establish a full-display magnified viewport in Mode 7, rather than a software font-size change.

### 13.1 Bit fields

| Bits | Encoding | Observed effect in Mode 7 |
|---|---|---|
| 3:2 | 00, 01, 10, 11 | Horizontal magnification 1×, 2×, 4×, 8× |
| 1:0 | 00, 01, 10, 11 | Vertical magnification 1×, 2×, 2×, 4× |
| 7:4 | — | Unknown; preserve unless explicitly testing |

Behavioral model for the low nibble:

```c
unsigned hx = 1u << ((c261 >> 2) & 3);
unsigned vy = 1u << ((c261 & 1) + ((c261 >> 1) & 1));
```

This expresses the observed factors, not the internal gate-level implementation. In particular, vertical settings 01h and 02h both appear to double height in text tests; scanline repetition, field behavior and pixel-level equivalence have not yet been compared. Combined settings other than 05h have not been systematically verified.

### 13.2 All low-nibble settings

Effective visible source resolution, assuming the standard Mode-7 640×400 raster and independent fields. Predicted combinations are not hardware confirmations.

| C261 | H | V | Source area (pixels) | Evidence |
|---|---:|---:|---|---|
| 00h | 1× | 1× | 640×400 | Hardware |
| 01h | 1× | 2× | 640×200 | Hardware |
| 02h | 1× | 2× | 640×200 | Hardware, approximate text observation |
| 03h | 1× | 4× | 640×100 | Hardware, approximate text observation |
| 04h | 2× | 1× | 320×400 | Hardware |
| 05h | 2× | 2× | 320×200 | Hardware |
| 06h | 2× | 2× | 320×200 | Predicted |
| 07h | 2× | 4× | 320×100 | Predicted |
| 08h | 4× | 1× | 160×400 | Hardware, approximate text observation |
| 09h | 4× | 2× | 160×200 | Predicted |
| 0Ah | 4× | 2× | 160×200 | Predicted |
| 0Bh | 4× | 4× | 160×100 | Predicted |
| 0Ch | 8× | 1× | 80×400 | Hardware (10 columns × 25 lines) |
| 0Dh | 8× | 2× | 80×200 | Predicted |
| 0Eh | 8× | 2× | 80×200 | Predicted |
| 0Fh | 8× | 4× | 80×100 | Predicted |

### 13.3 QXZOOM.COM real-hardware test

The diagnostic draws a static 640×400 monochrome image with four distinct letters A/B/C/D, one in each quadrant, with a central cross. It writes the image once using column-centric Mode-7 VRAM, protects against the BIOS cursor with 0000:089C bit 0, and then changes only the three display registers as SPACE advances. No text output or framebuffer redraw occurs between steps.

| Step | C261 | C462 | C663 | Observed display |
|---:|---|---|---|---|
| 1 | 00 | 00 | 00 | A, B, C, D |
| 2 | 04 | 00 | 00 | A and C |
| 3 | 04 | 28 | 00 | B and D |
| 4 | 01 | 00 | 00 | A and B filling display |
| 5 | 01 | 80 | 00 | C and D filling display |
| 6 | 05 | 00 | 00 | A filling display |
| 7 | 05 | 28 | 00 | B filling display |
| 8 | 05 | 80 | 00 | C filling display |
| 9 | 05 | A8 | 00 | D filling display |
| 10 | 05 | 14 | 64 | Central cross and approximately one quarter of each letter |

All values in this table are hexadecimal. Observations were reported by the physical-machine operator; the sequence was checked against QXZOOM.S. No oscilloscope measurements or pixel-exact captures were made.

This establishes that display-origin selection and magnification compose: the origin is selected in source framebuffer coordinates and the selected region is enlarged to fill the display. The central case demonstrates selection beyond fixed quadrants.

### 13.3.1 Color Mode 2 on real hardware

Tested on 2026-12-28 with a color profile in `D068`:

| C261 | C462 | C663 | Program | Result |
|---|---|---|---|---|
| 05 | 00 | 00–64, changing every frame | `PCOLOR2.EXE`, key `V` | The left half of the screen (320×100 pixels) fills the display and scrolls smoothly, in the right colors |
| 04 | 00 and 28 | 00 | `HALLEY.EXE` | 320×200 screen with eight colors; `C462` changes between two pages |

`HALLEY.EXE` also passes briefly through `09h` and `0Fh`. Those settings were not checked one by one.

Mode 2 has 200 lines, so a vertical factor of 2 leaves 100 visible lines and a factor of 4 leaves 50.

### 13.3.2 C261 in the BIOS mode records

`C261` is also how the BIOS makes the 320-pixel modes. Modes 0, 1, 4 and 5 load `C261 = 04h`, which doubles every pixel horizontally and leaves 40 byte columns in view.

With the monochrome monitor setting, the BIOS sets bit 0 as well in every mode except 7, so that 200 lines fill the 400-line display. A program should read the shadow at `0000:0809` and add its own bits to it:

```text
if shadow bit 0 = 0:  zoom 2x2 = shadow OR 05h
if shadow bit 0 = 1:  zoom 2x2 = shadow OR 07h
```

The second case follows from the vertical bits in 13.1 and has not been tested.

### 13.4 Programming the viewport

For Mode 7, the following model is consistent with the tests:

```text
source_x = (C462 & 7Fh) * 8
source_y = C663 + (200 if C462 bit 7 is set, else 0)
source_width  = 640 / horizontal_zoom
source_height = 400 / vertical_zoom
```

For modes 0–6:

```text
source_x = (C462 & 7Fh) * 8 + screen_x / horizontal_zoom
source_y = C663 + screen_y / vertical_zoom
visible width  = 640 / horizontal_zoom
visible height = 200 / vertical_zoom          (color profile)
```

For non-wrapping viewports use byte-aligned X and a valid source Y within 0..399. The baseline origin registers support circular scrolling; precise wrap behavior and single-step granularity with every zoom factor remain to be tested.

Example: a 320×200 viewport starting at (160,100), expanded to the full screen:

```asm
mov ax,8000h
mov es,ax
mov byte ptr es:[0C261h],05h
mov byte ptr es:[0C462h],14h
mov byte ptr es:[0C663h],64h
```

Save and restore the application's known register state and BIOS shadows as appropriate; do not assume that hardware registers are readable. Avoid BIOS screen output during the diagnostic, preserve the monitor profile and protect against cursor interference. The example assumes Mode 7, zero upper C261 bits, and application ownership of the display.

A 2×2 viewport requires only 8,000 bytes of visible 1-bpp pixel data versus 32,000 for the full Mode-7 image. This is not a reduction in allocated VRAM or an automatic CPU speedup; software must restrict rendering to the smaller source area and retain the normal address strides.

The experiments establish movable full-display enlargement, not an inset magnifying window with unchanged surrounding pixels. Upper C261 bits, combinations marked predicted, and wrapping while magnified remain open.

### 13.5 BIOS mode records and remaining control locations

The BIOS disassembly's mode setup calls the 11-register write loop (sub_F18B5). Raw ROM inspection also locates the ordered address table and following mode records. The base records below precede monitor-dependent adjustments (notably D068 and C261 bit 0 in some non-Mode-7 configurations, and alternative color bytes).

| Mode | C060 | C261 | C462 | C663 | D068 | D269 | D46A | C864 | CA65 | CC66 | CE67 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0, 1 | 11 | 04 | 00 | 00 | 00 | 07 | 77 | 10 | 54 | 32 | 76 |
| 2, 3 | 31 | 00 | 00 | 00 | 00 | 07 | 77 | 10 | 54 | 32 | 76 |
| 4, 5 | 11 | 04 | 00 | 00 | 00 | 07 | 77 | 50 | 73 | 50 | 73 |
| 6 | 31 | 00 | 00 | 00 | 00 | 07 | 77 | 10 | 54 | 32 | 76 |
| 7 | 35 | 00 | 00 | 00 | 00 | 07 | 77 | 10 | 54 | 32 | 76 |

All values are hexadecimal. Source: [M25141CA BIOS disassembly](../roms/MBM27256%40DIP28_EPSON_ABACUS_M25141CA.BIN.asm) and corresponding ROM image. The raw D068 zero is a table placeholder, not the runtime monitor profile. The C060 correlations are not a complete independent bit decode; C060 and C261 are programmed together by normal BIOS mode initialization.

---

## 14. MAME Implementation Notes

MAME should follow the physical hardware rules even if older emulator behavior allowed software to work with an always-column-oriented mapping.

### 14.1 Required D068 behavior

Conceptually:

```text
if D068.7 == 0:
    CPU uses column-oriented mapping

if D068.7 == 1:
    CPU uses row-oriented mapping
```

Mode 7 additionally changes the lower-half segment alias:

```text
column:
    top    = 8000h
    bottom = 8010h

row:
    top    = 8000h
    bottom = 9000h
```

### 14.2 Display origin is independent

`C462` and `C663` must be implemented as display-fetch origin state, not as consequences of the CPU VRAM layout.

At minimum:

```text
C462[6:0] = horizontal byte-column origin
C462[7]   = Mode-7 200-line half selector
C663      = vertical scanline origin within selected half
```

### 14.2.1 Magnification

Implement C261 as display-fetch magnification independent of CPU layout and source-origin selection. Do not simply resize the logical framebuffer when a zoom bit changes. For the tested Mode-7 settings the output samples a smaller source region beginning at C462/C663; the same VRAM contents remain accessible. Reproduce all ten QXZOOM steps above, then validate higher combined factors, wrapping and the distinct vertical bits before claiming full accuracy. This is a reference specification, not a claim that the current MAME driver already implements it.

Apply the horizontal factor only once. The 40-column width of modes 0, 1, 4 and 5 already comes from `C261 = 04h`. A driver that also derives 40 columns from `C060 = 11h` would show those modes twice as wide as they should be.

### 14.2.2 Color planes and palette

```cpp
// a = physical address - 0x80000, with the register offsets already handled.
// Returns -1 = no pixel, 0 = blue, 1 = green, 2 = red, 3 = combined write.
static int gavdp_decode(uint32_t a, bool row_layout, int &xbyte, int &y)
{
	const int seg = (a >> 16) & 1;
	int plane;
	if (row_layout)
	{
		static const int8_t map[4] = { 0, 2, 1, 3 };    // 8000 8008 9000 9008
		xbyte = a & 0x7f;
		y = (a >> 8) & 0xff;
		plane = map[(seg << 1) | ((a >> 7) & 1)];
	}
	else
	{
		static const int8_t map[4] = { 0, 1, 2, 3 };    // 8000 8010 9000 9010
		xbyte = (a >> 9) & 0x7f;
		y = a & 0xff;
		plane = map[(seg << 1) | ((a >> 8) & 1)];
	}
	return (xbyte < 80 && y < 200) ? plane : -1;
}
```

Test addresses, each written with `FFh`:

| `D068.7` | Address | Plane | X, Y |
|---:|---|---|---|
| 0 | `8000:0200` | blue | 8, 0 |
| 0 | `8010:0205` | green | 8, 5 |
| 0 | `9000:9EC7` | red | 632, 199 |
| 0 | `9010:0A64` | all, from `D269` | 40, 100 |
| 1 | `8008:0501` | red | 8, 5 |
| 1 | `9000:0501` | green | 8, 5 |
| 1 | `9008:C74F` | all, from `D269` | 632, 199 |

### 14.3 Remove the obsolete D068 "bit 8 scroll mode" model

`D068` is byte-written by the BIOS.

The current evidence supports bit 7 as the row/column organization selector. The earlier theory that `D068` had a "bit 8 scroll/erase mode" is not valid and should not be implemented.

Scrolling and clearing should instead be understood from the actual BIOS memory operations and the `C462/C663` display-origin mechanism.

### 14.4 Suggested emulator validation

A useful validation suite should test:

1. `D068.7=0` + column formula -> correct geometry.
2. `D068.7=1` + row formula -> same correct geometry.
3. Wrong formula under either organization -> expected characteristic distortion.
4. Mode-7 column lower half at `8010h`.
5. Mode-7 row lower half at `9000h`.
6. `C462` increments -> 8-pixel horizontal origin steps.
7. `C462.7` -> swap Mode-7 200-line halves.
8. `C663` increments -> one-scanline vertical origin steps.
9. BIOS character output -> leaves column organization selected.
10. BIOS pixel operation -> leaves row organization selected.
11. Cursor disabled with `CX=2000h` -> no periodic cursor-induced D068 switch.

---

## 15. Native Software Guidance

Applications should explicitly select the VRAM organization they require.

Do not depend on the organization left behind by an earlier BIOS call.

A safe policy is:

1. Preserve the monitor-profile bits.
2. Select row or column state explicitly.
3. Use the addressing formula that matches that state.
4. Avoid BIOS character output while temporarily using application-owned row mode.
5. If the BIOS cursor remains active, protect temporary row-mode operations.
6. If the BIOS cursor is permanently disabled, cursor-blink interference with `D068` is eliminated.

For monochrome Mode 6:

```text
column combined writes -> 9010h
row combined writes    -> 9008h
```

In color modes, set the colors in `D269` before a combined write (section 12.1), and use the plane segments that belong to the selected layout (section 6.0).

Write to VRAM in **bytes**. On real hardware, word writes (`STOSW`, `MOVSW`) produce visible snow. Byte writes do not, and neither do byte or word reads.

This permits primitives to choose the most efficient organization:

| Primitive | Natural organization |
|---|---|
| long horizontal line | row |
| horizontal fill / clear | row |
| staff line / beam | row |
| glyph | column |
| vertical stem | column |
| software cursor / sprite | column |
| arbitrary RMW pixel | explicitly managed |

---

## 16. Confirmed vs. Unresolved

### Confirmed on real hardware

- `D068.7=0` selects column-centric CPU addressing.
- `D068.7=1` selects row-centric CPU addressing.
- Mode-7 column mapping uses `8000h / 8010h`.
- Mode-7 row mapping uses `8000h / 9000h`.
- `C462[6:0]` changes the horizontal origin in 8-pixel steps.
- `C462.7` swaps the two Mode-7 200-line display halves.
- `C663` changes vertical origin one scanline per increment.
- Mode-6 `9010h` works as a column-oriented combined write aperture.
- Mode-6 `9008h` works as the row-oriented combined write aperture in the diagnostic.
- BIOS video-busy protection prevents software-cursor interference during row-oriented access.
- `D269.7` disables/blanks the display.
- Color planes in the column layout: `8000h` blue, `8010h` green, `9000h` red, `9010h` combined.
- Color planes in the row layout: `8000h` blue, `8008h` red, `9000h` green, `9008h` combined.
- `D269` bits 2:0 and 6:4 set the colors of a combined write.
- `C261` magnification and `C663` line-by-line scrolling work in color Mode 2.
- Word writes to VRAM cause snow; byte writes do not.
- `C864`, `CA65`, `CC66` and `CE67` are a palette: one nibble per color, with red and green exchanged in the value. Changes show at once, in modes 2, 4 and 6.
- `C261` selects independent magnification; observed horizontal factors 1/2/4/8× and vertical factors 1/2/2/4×.
- All ten QXZOOM viewport steps succeeded on a physical QX-11.

### Confirmed by BIOS analysis and consistent with hardware observations

- BIOS mode initialization selects row-centric access.
- BIOS pixel read/write selects row-centric access.
- BIOS scroll/clear paths select row-centric access.
- BIOS character rendering selects column-centric access.
- BIOS software cursor selects column-centric access.
- Mode-7 BIOS display-origin code splits a 400-line origin between `C462.7` and `C663`.
- Modes 0–6 share one three-plane format; modes 4 and 5 differ in width and palette values.
- Modes 0, 1, 4 and 5 get their 320-pixel width from `C261 = 04h`.
- `D068` lower-profile values are selected from `02h`, `03h`, `05h`, and `07h`.

### Still unresolved

- exact electrical/timing meaning of `D068` bits 2..0 beyond the known profile values
- exact mapping of `03h`, `05h`, and `07h` to the three color monitor configurations
- function, if any, of `D068` bits 6..3
- full bit decode of `C060`; function of `D46A` and of `D269` bit 3
- C261 upper nibble, exact vertical-bit distinction, untested combined magnifications, and wrapping while magnified
- read semantics of the combined/broadcast apertures
- any additional undocumented GAVDP modes or aliases

---

## 17. Summary

The QX-11 framebuffer should no longer be described as simply column-oriented.

The GAVDP exposes the same framebuffer through two selectable CPU organizations:

```text
D068.7 = 1 -> row-centric
D068.7 = 0 -> column-centric
```

The BIOS deliberately uses both:

```text
mode set / pixels / clears / scrolling -> row
characters / software cursor           -> column
```

The display origin is a separate mechanism:

```text
C462[6:0] -> horizontal byte-column origin
C462[7]   -> Mode-7 200-line half selector
C663      -> vertical scanline origin within that half
```

C261 controls the magnification of the selected source region, independently of the CPU VRAM layout. In the verified 2×2 case, C462/C663 can select any of the four quarters or the central region without moving VRAM contents.

In the color modes, three planes hold blue, green and red. `D269` lets one byte write set all three, and four palette registers define how each of the eight color numbers looks.

This model is supported by repeatable real-QX-11 tests and BIOS analysis and should be used as the reference behavior for future QX-11 software and emulator work.
