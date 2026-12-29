# Epson QX-11 gate arrays

Five Epson gate arrays on the **VENUS** motherboard share the work of memory access, interrupt delivery, peripheral I/O, floppy control and video. The [board photographs](../photos/motherboard/README.md) establish all five Epson markings. Fujitsu's drawings for the PX-4 explain how to read those markings and provide a useful comparison for the QX-11.

| Chip | Epson marking | Role on the QX-11 | Board photo |
|---|---|---|---|
| [GAVEMR](#gavemr) | `E01038EA` | DRAM addressing and timing, ROM selection, master clock input | [Memory](../photos/motherboard/MB_GAVEMR-RAM50256.jpg) |
| [GAVNIT](#gavnit) | `E01045EA` | Interrupt masking and delivery, system timer, serial transmit and receive clocks | [Timer and I/O](../photos/motherboard/MB_ROM_Gate-Arrays_RTC.jpg) |
| [GAVNIO](#gavnio) | `E01039EA` | Keyboard interface and shared peripheral I/O, likely serial data handling | [Timer and I/O](../photos/motherboard/MB_ROM_Gate-Arrays_RTC.jpg) |
| [GAFDDC](#gafddc) | `E01037EA` | Drive control and status between the floppy controller and the drives | [Floppy interface](../photos/motherboard/MB_GAFDDC_D765_SED_RTC_SOUND.jpg) |
| [GAVDP](#gavdp) | `E02032EA` | Video memory layout, display origin, magnification and raster output | [Video](../photos/motherboard/MB_GAVDP_VRAM_FD_Connector.jpg) |

[The Fujitsu discovery](#the-fujitsu-discovery) · [Clock and interrupt path](#clock-and-interrupt-path) · [Open hardware checks](#open-hardware-checks) · [Sources](#sources)

## The Fujitsu discovery

The 1984 *PX-4 Technical Manual* includes a [Fujitsu MB62H marking drawing][mark] and [five sheets of internal logic][logic]. The title block on sheet 04 identifies Epson as the designer on 24 May 1983 and Fujitsu as the drafter on 26 May. The drawing identifies the module as `H62114`. Epson's [device specification][spec] identifies the part as `MB62H114`.

Fujitsu reserved two lines on the package for the customer's identifiers. In the example, the first reads **E01035EA** and the second **GAPNIO**. The bottom line, `8350 E00`, records the set and arranging numbers. That explains how a Fujitsu device can carry only Epson's identifying marks. The drawing supplies the following three mappings.

| PX-4 (PINE) name | Epson code | Fujitsu model | Documented function |
|---|---|---|---|
| GAPNIT | `E01033EA` | `MB62H112` | Address decoding, interrupts, timer and baud-rate generation |
| GAPNDL | `E01034EA` | `MB62H113` | DRAM addressing, memory timing and LCD control |
| GAPNIO | `E01035EA` | `MB62H114` | Serial transmitter and receiver, printer, cartridge, LEDs and speaker |

The [PX-4 hardware description][pine] estimates about 800 CMOS cells for GAPNDL. The GAPNIO sheets show how counters, buffers, registers and control logic implement peripheral functions. The separate 7508 microcontroller runs its own program. This distinction matters when looking for firmware or trying to reproduce a gate array in programmable logic.

**What carries over to the QX-11?** The division of work between the PX-4 timer and serial interface matches the QX-11 measurements below. The package layout and numbering also suggest a related design. No located drawing pairs any of the five QX-11 Epson codes with a Fujitsu model. Neither the manufacturer of each QX-11 part nor its internal circuit can be established by extrapolating the PX-4 numbers.

### A second comparison from the QX-16

[Epson's QX-16 manual][qx16a] lists **GAIBVA / MB62H159** and **GAIBVD / MB63H137** on the optional APX-ICRT video board (Table 1-3, paired in table order). GAIBVA handles video addresses and access timing. GAIBVD handles display data, attributes and output. These are separate from the QX-11 motherboard's GAVDP.

The [PX-4 GAPNIO pinout][pins] and [QX-16 Tables 2-45 and 2-46][qx16b] put ground on **12 and 52** and supply on **33 and 73** across all three 80-pin packages. That is a useful continuity check on an unpowered board. Confirm the rails independently before applying power. Shared power pins establish neither signal compatibility nor interchangeability.

### Japanese dictionary board

The reported marking on IC 1A of the QC-11 **VNS-KN** dictionary ROM board is `E01040EA`. This optional board is separate from the five motherboard devices. ROM selection and address latching are plausible jobs for its gate array. Its Fujitsu number, jumper functions, register interface and any hardware support for dictionary searches remain unknown.

## GAVEMR

**Memory and system timing.** The package and board legend both read `GAVEMR`. Earlier notes use `GAVNMR` for this location. The [memory investigation](GAVEMR.md) identifies much more than refresh logic.

| Board observation | What it establishes |
|---|---|
| Pins 1–3 connect to ROMI `/OE`, ROMI `/CE` and ROMID `/CE` respectively | GAVEMR participates in ROM selection. |
| Pins 4–11 carry the low multiplexed bus lines. Pins 74–80 carry A14 down to A8 and pins 68–71 carry A16/S3 through A19/S6. | The chip can observe CPU addresses and bus activity. |
| Pins 21–23 connect to DRAM address lines. Pins 26–28 carry `/WE`, `/RAS` and `/CAS`. | GAVEMR supplies DRAM addresses and access strobes. |
| Changing a jumper on a board with sixteen 256 Kbit DRAMs changed detected memory from 128 to 512 KiB. | Memory configuration changes without replacing the DRAMs. |
| GAVEMR pin 35 measures about 14.75 MHz. | The oscillator reaches the memory controller. |

The working model places DRAM refresh sequencing and clock division here. The refresh method, exact bus arbitration, wait-state logic and individual expansion-bus outputs still need direct tracing. See the [pin 57 discrepancy](#open-hardware-checks) before using that pin as a clock reference.

## GAVNIT

**Interrupts and timing.** The 8088 writes a 16-bit interrupt mask through ports `04h/05h`. The BIOS changes the mask while servicing an interrupt. The [interrupt-controller notes](gavnit.md) document this behavior and the vector assignments.

| Vector | Source |
|---|---|
| `INT 70h` | Power-off request |
| `INT 71h` | Native timer |
| `INT 74h` | Floppy controller |
| `INT 75h` | Keyboard |
| `INT 77h` | Built-in serial interface |
| `INT 7Ah` | Real-time clock |

### Clock and interrupt path

The measured master and intermediate clocks are consistent with **14.7456 MHz ÷ 3 = 4.9152 MHz**. Two GAVNIT outputs measured 307.2 kHz at 19,200 baud and 614.4 kHz at 38,400 baud. Both are 16 times the selected baud rate, consistent with transmit and receive clocks. The [PX-4 serial specification][serial] independently describes this split between GAPNIT and GAPNIO.

```mermaid
flowchart TD
    OSC["14.7456 MHz oscillator"] --> MR["GAVEMR pin 35"]
    MR -.->|proposed divide by 3| CLK["4.9152 MHz near GAVNIT"]
    CLK -.-> IT["GAVNIT"]
    IT --> SER["Measured serial clocks"]
    SER -.->|likely TXC and RXC| IO["GAVNIO"]
    IT -.->|proposed 614.4 kHz timer base| CMP["Timer compare event"]
    CMP --> ISR["INT 71h · about 400 Hz"]
    ISR -->|"BIOS divides by 4"| CUR["Cursor service · about 100 Hz"]
    ISR -->|"BIOS divides by 22"| TICK["BIOS tick and INT 1Ch · about 18.18 Hz"]
```

The dashed paths are hypotheses. A divide-by-eight stage would give 614,400 Hz from 4,915,200 Hz. With the BIOS interval of `0600h` (1,536 counts), that predicts exactly 400 events per second. The scope showed approximately 2.5 ms between requests. A short RTC-referenced test gave about 394 Hz inferred from the slower BIOS tick. The precise prescaler location and whether the timer shares the serial clock source remain open.

**What the ROM proves.** The `INT 71h` handler reads ports `00h/01h`, adds the interval at `0000:2180` and writes the result back. BIOS code performs both slower divisions.

| BIOS RAM | Initial value | Use |
|---|---|---|
| `0000:2180` | `0600h` | Word added to the next timer deadline |
| `0000:2182` | `04h` | Byte countdown to the cursor service at `F27E8h`. Further software timing controls visible blinking. |
| `0000:2183` | `16h` (22) | Byte countdown to the BIOS time update at `0040:006C` and the call to `INT 1Ch` |

Halving `2180h` to `0300h` raised the measured slow tick from 17.9 to 35.4 Hz. Writing `2183h` once changes only the current countdown. At `F486Ch` the BIOS reloads 22 before updating the clock and calling `INT 1Ch`. Repeatedly shortening this countdown speeds up BIOS timekeeping as well as the callback.

## GAVNIO

**Keyboard and peripheral I/O.** The BIOS exchanges commands and data at `0Ch` and reads status at `0Dh`. A completed keyboard event reaches the CPU as `INT 75h`. On the bench, writing `41h` and `47h` to `0Ch` illuminated the ALPHA and SHIFT indicators respectively. Lighting the ALPHA LED alone did not change the keyboard's case state.

The [MAME keyboard implementation](../mame/src/mame/epson/gavnio.cpp) models a 1,200 bit/s clocked frame with a start bit, eight data bits, odd parity and a stop bit. This describes the emulator's model of the link.

The [I/O investigation](gavnio.md) documents a shared interface. Joystick selection uses bit 5 of port `0Fh`, and the joystick routine samples bits 3–7 at `0Eh`. The floppy path uses those same ports for other functions. The serial data engine is tentatively assigned to GAVNIO by analogy with GAPNIO. The actual routing of the two GAVNIT clock outputs remains to be traced.

## GAFDDC

**Floppy drive interface.** The µPD765A handles floppy commands and results, the SED9421 separates read data, and GAFDDC handles the drive interface. The QX-11 observations below describe the whole interface. Locating each latch inside GAVNIO or GAFDDC requires additional tracing.

| Access | Observed use |
|---|---|
| Read `0Eh` | Bits 0 and 1 carry drive A and B status. |
| Write `04h` or `08h` to `0Fh` | Select drive A or B. The corresponding spindle starts. |
| Write `10h`, then `00h` to `0Fh` | BIOS terminal-count pulse sequence for the µPD765A path. |
| Read `12h`, transfer at `13h` | µPD765A main status and data, respectively. |

The [QX-16 GAFDDC pin description][qx16b] (Table 2-33, pp. 2-61–2-62) gives useful test points. Pin 35 selects 48/96 TPI, pins 66 and 80 are 3½-inch drive inputs, and pins 69–72 and 74–77 drive the two sets of stepper phases. Epson marks the 3½-inch inputs unused on the QX-16. The shared GAFDDC name makes these candidates for QX-11 tracing. The manual does not establish a matching QX-11 die or pinout.

## GAVDP

**Display and VRAM.** GAVDP converts video memory into the displayed raster. It controls how the CPU accesses the 48 KiB of VRAM and where the display begins reading it. This distinction explains why a program can scroll the screen without moving the bitmap.

| Physical address | Function established on the QX-11 |
|---|---|
| `8D068h` | Bit 7 selects column-major (0) or row-major (1) CPU access. Bits 2–0 select the monitor profile. |
| `8C462h` | Bits 6–0 select the horizontal byte column. In Mode 7, bit 7 selects the 200-line half. |
| `8C663h` | Vertical origin in scanlines within the selected half. |
| `8C261h` | Independent horizontal and vertical magnification, in Mode 7 and in color Mode 2. |
| `8D269h` | Bits 2–0 and 6–4 set the colors of a combined three-plane write. Bit 7 blanks the display. |

In 640 × 400 monochrome Mode 7 with column-major access, each eight-pixel column starts `0200h` bytes after the previous one. Within a column, rows 0–199 start at offset `0000h` and rows 200–399 at `0100h`. See the [full 11-register map, addressing formulas and zoom tests](GAVDP.md) for the other layouts and modes.

The [earlier emulator notes](https://github.com/pradavic-1972/epson-qx11-research/blob/0e404cc08355715cce2b1c464bba99a7a4ecfddb/Reverse%20Engineering/gate-arrays.md) record a scrolling gap and a missing row-clear operation. Use the hardware tests above when interpreting those observations. The earlier fixed column layout and complete attribute-bit assignments have been superseded.

## Open hardware checks

1. **Resolve GAVEMR pin 57.** An earlier continuity table labels it ALE. A later scope note associates it with about 4.92 MHz through a 74HC08. Recheck the pin numbering and continuity to the 8088 ALE pin and the buffer. Compare both traces during bus activity and idle periods. An ALE pulse follows bus cycles, whereas a continuous clock keeps running.
2. **Identify the serial clock destination.** Trace the two baud-dependent GAVNIT outputs into GAVNIO. An asymmetric transmit/receive setting can help distinguish TXC from RXC.
3. **Separate memory access from refresh.** Capture `/RAS`, `/CAS`, the DRAM address lines and CPU bus activity together. Identify cycles that occur without a CPU memory request before assigning a refresh scheme.
4. **Verify drive signals.** Compare the QX-16 stepper and drive-type pins with the unpowered QX-11 board and its actual drive connectors before transferring the pin names.

## Sources

- [QX-11 motherboard gallery](../photos/motherboard/README.md), [memory traces](GAVEMR.md), [interrupt masks](gavnit.md), [I/O tests](gavnio.md) and [video experiments](GAVDP.md). The timing observations come from QX-11 scope and RTC measurements. ROM landmarks are from the QX-11 ROMID disassembly, including `INT_71`, `loc_F486C`, `sub_F27E8` and initialization in `sub_F492D`.
- Epson, *PX-4 Personal Computer Technical Manual*, 13 August 1984. PDF pages [113–114][pine] (gate arrays and 7508), [265–280][spec] (GAPNIO), [297–299][dc] (electrical data, marking and pinout) and [300–304][logic] (Fujitsu H62114 drawings). [Alternate scan][mirror].
- Epson, *QX-16 Technical Manual*, January 1985. [Chapter 1][qx16a], Table 1-3. [Chapter 2][qx16b], Tables 2-33, 2-45 and 2-46.

[Research index](README.md) · [IC inventory](../ICs/Readme.md) · [QX-11 and QX-16 topic guide](../CROSS_REFERENCES.md)

[pine]: https://electrickery.hosting.philpem.me.uk/comp/px4/doc/Epson_PX-4TechnicalManual_1984.pdf#page=113
[spec]: https://electrickery.hosting.philpem.me.uk/comp/px4/doc/Epson_PX-4TechnicalManual_1984.pdf#page=265
[serial]: https://electrickery.hosting.philpem.me.uk/comp/px4/doc/Epson_PX-4TechnicalManual_1984.pdf#page=280
[dc]: https://electrickery.hosting.philpem.me.uk/comp/px4/doc/Epson_PX-4TechnicalManual_1984.pdf#page=297
[mark]: https://electrickery.hosting.philpem.me.uk/comp/px4/doc/Epson_PX-4TechnicalManual_1984.pdf#page=298
[pins]: https://electrickery.hosting.philpem.me.uk/comp/px4/doc/Epson_PX-4TechnicalManual_1984.pdf#page=299
[logic]: https://electrickery.hosting.philpem.me.uk/comp/px4/doc/Epson_PX-4TechnicalManual_1984.pdf#page=300
[mirror]: https://device.report/m/f548667e6500c6d121ceba049cf1eec9a5bd5f5ffeab452800397d5bc140b109.pdf#page=298
[qx16a]: https://www.vintagecomputer.net/fjkraan/comp/qx10/doc/QX16-tech-ch1.pdf#page=14
[qx16b]: https://www.vintagecomputer.net/fjkraan/comp/qx10/doc/QX16-tech-ch2.pdf
