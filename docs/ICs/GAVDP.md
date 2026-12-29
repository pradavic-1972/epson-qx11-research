# GAVDP — Epson QX-11 Gate Array Video Display Processor

**Technical reference index — updated 2026-12-28**

The GAVDP is Epson's native video gate array, distinct from the optional IBM-compatible ICRT card. The canonical, hardware-tested register reference is [GAVDP reverse-engineering notes](../../Reverse%20Engineering/GAVDP.md). This page replaces the obsolete fixed-column-only description.

## Current findings

- Native Mode 7: 640×400 monochrome; native color graphics: 640×200, eight digital RGB colors (see [RGB Color Graphics](../../Reverse%20Engineering/QX11_RGB_Color_Graphics.md)).
- 48 KB physical VRAM; CPU-visible aliases and strides depend on the selected mode and D068 bit 7 (row-centric or column-centric).
- Eleven memory-mapped byte control locations, plus BIOS RAM shadows; these are not eleven physical registers in conventional RAM.
- Hardware display origin and magnification operate independently of CPU VRAM addressing.
- Real QX-11 testing on December 13, 2026 confirmed C261 horizontal zoom up to 8× and vertical zoom up to 4× in Mode 7, and movable 2×2 full-display viewports.
- Testing on December 28, 2026 confirmed magnification and line-by-line scrolling in color Mode 2, and the address of each color plane in both CPU layouts.

## Register reference

Offsets are relative to segment 8000h.

| Register | Function / current evidence |
|---|---|
| C060 | Base mode/page configuration; partial BIOS decode |
| C261 | Hardware magnification: bits 3:2 = 1/2/4/8× horizontal; bits 1:0 = observed 1/2/2/4× vertical; high nibble unknown |
| C462 | Horizontal byte-column origin (bits 6:0); Mode-7 half selection (bit 7) |
| C663 | Vertical line origin within selected half |
| C864, CA65, CC66, CE67 | Palette, one nibble per color (values from the BIOS; colors seen in modes 4 and 6 agree, mode 2 not yet tested) |
| D068 | CPU row/column organization (bit 7), monitor profile (bits 2:0), unknown bits 6:3 |
| D269 | Colors of combined writes: 1 bits (2:0) and 0 bits (6:4); display blanking (bit 7) |
| D46A | Unknown control, BIOS base value 77h |

## Color planes

| Plane | Column layout (D068.7 = 0) | Row layout (D068.7 = 1) |
|---|---|---|
| Blue | 8000h | 8000h |
| Green | 8010h | 9000h |
| Red | 9000h | 8008h |
| Combined write | 9010h | 9008h |

For the full register map, BIOS mode records, all ten QXZOOM hardware observations, programming examples and evidence limits, see the [canonical GAVDP article](../../Reverse%20Engineering/GAVDP.md). For detailed CPU address formulas and display-origin behavior see [VRAM organization and display-origin registers](../../Reverse%20Engineering/QX11_GAVDP_D068_C462_C663_REVERSE_ENGINEERING.md).

The [June 1985 ASCII QC-11 prototype report](../../magazine-scans/ascii_jun1985/QC11_Article/translation.en.md) describes independent magnification of any part of the screen. Our export QX-11 experiments substantiate a movable magnified viewport; a selective inset magnifier has not been found.
