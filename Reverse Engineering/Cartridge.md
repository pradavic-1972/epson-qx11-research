# Epson QX-11 ROM Cartridge Boot & Filesystem Mechanism (Confirmed)

This document summarizes **confirmed, tested behavior** of the Epson QX-11 ROM cartridge mechanism.
All items below have been validated experimentally.

The findings show that the QX-11 cartridge system is capable of:
- executing code during boot
- exposing a DOS filesystem
- participating in CONFIG.SYS / AUTOEXEC.BAT processing
- deferring disk-based drivers
- and very likely **bootstrapping an alternate operating system**

---

## 1. ROM Mapping

- Cartridge ROM is memory-mapped by the BIOS.
- Observed mappings:
  - **0xC0000** → cartridge filesystem appears as **drive L:**
  - **0xA0000** → cartridge filesystem appears as **drive K:**
- BIOS scans cartridges during POST.

---

## 2. Cartridge Header (offset 0x00)

### Required signature

| Offset | Size | Value |
|------:|-----:|------|
| 0x00 | WORD | **E5 56** (`56E5h`) |

Without this signature, the BIOS ignores the cartridge.

---

## 3. Execution Control (offset 0x08)

| Offset | Size | Meaning |
|------:|-----:|--------|
| 0x08 | BYTE | Execution / validation flags |

### Confirmed behavior

- When **bit 0x80 is set** (e.g. value `0xC0`):
  - The BIOS treats the cartridge as **executable**
  - Control is transferred to **offset `0x20`** in the cartridge

Execution occurs **after the IVT, INT 10h, INT 13h, and DOS infrastructure are already active**.

---

## 4. Segment Validation (offset 0x0B)

| Offset | Size | Meaning |
|------:|-----:|--------|
| 0x0B | BYTE | Expected load segment (high byte) |

- Must match the segment where the cartridge is mapped:
  - `0xC0000` → `0x0B = C0`
  - `0xA0000` → `0x0B = A0`
- If the value does not match:
  - the cartridge is not recognized 
  
---

## 5. Filesystem Enable (offset 0x0C)

| Offset | Size | Meaning |
|------:|-----:|--------|
| 0x0C | BYTE | Filesystem indicator |

- **`0x04`** → cartridge contains a **DOS-accessible filesystem**
- Other values do **not** mount a filesystem

---

## 6. Volume / Module Name (offset 0x10)

| Value | Meaning |
|------|--------|
| `SYSTEM` | ROM-resident MS-DOS / COMMAND.COM storage (drive **J:**) |
| `FOREIGN` | ROM cartridge providing drivers or services |

---

## 7. Driver Deferral (FOREIGN cartridge)

QX-11 disk-supplied device drivers implement a ROM detection mechanism:

- If a cartridge with volume name **`FOREIGN`** is mapped at **0xC0000**
- The disk driver **does not load**
- The driver reports that the device is available in the ROM cartridge

This confirms Epson designed cartridges to **replace disk drivers cleanly**.

---

## 8. ROM Filesystem Layout

When `offset 0x0C = 0x04`, the cartridge exposes a filesystem.

### Filesystem start
- **Offset `0x40`** from the start of the cartridge

### Geometry (confirmed)

| Parameter | Value |
|---------|------|
| Bytes per sector | **32 bytes** |
| Sectors per cluster | **32** |
| Cluster size | **1024 bytes (1 KB)** |
| FAT type | FAT12-style |
| FAT copies | 1 |

---

## 9. Filesystem Structure

```
0x40  Boot sector / BPB (32 bytes)
0x60  FAT (packed FAT12)
...   Root directory (32 bytes per entry)
...   Data area (cluster-based)
```

- Standard DOS 8.3 directory entries
- DOS packed date/time supported
- Accessible via standard DOS APIs

---

## 10. DOS Boot Integration (CONFIRMED)

The cartridge filesystem is fully integrated into the DOS boot process.

### Confirmed behavior
- **CONFIG.SYS stored in the cartridge is read and executed**
- Cartridge participates in normal DOS boot probing
- Cartridge is treated as a valid DOS drive during boot

Given this, **AUTOEXEC.BAT stored in the cartridge will also be executed**.

---

## 11. Drive Letters

| Cartridge mapping | Drive |
|------------------|------|
| 0xC0000 | **L:** |
| 0xA0000 | **K:** |
| SYSTEM ROM DOS | **J:** |

---

## 12. Executable Cartridge Summary

To create an executable cartridge:

- `0x00 = E5 56`
- `0x08` with execution enabled (working value: `0xC0`)
- `0x0B` = mapped segment high byte
- Entry code at **offset `0x20`**

Execution begins at:

```
<segment>:0020
```

---

## 13. Implication: Alternate OS Booting

Because:
- cartridge code executes during boot
- cartridge can override drivers
- cartridge participates in CONFIG.SYS
- and cartridge can load arbitrary code

**This mechanism is very likely capable of bootstrapping an operating system other than the built-in MS-DOS 2.11**, such as:
- another DOS version
- FreeDOS kernel
- or a custom BIOS-compatible OS

Testing this is the next step.

---

## 14. Conclusion

The Epson QX-11 ROM cartridge system is a **BIOS-managed bootstrap mechanism**, not a simple ROM disk.

It supports:
- executable ROM modules
- ROM-resident DOS filesystems
- driver replacement
- full DOS boot integration

This makes the QX-11 one of the few early IBM-PC-compatible systems with a **designed-in ROM OS boot path**.

---

## 15. Cartridge Hardware — 256 KiB ROM Cartridge (Revision F)

The cartridge interface is a memory-mapped, read-only expansion interface. The replacement cartridge developed for this project uses a single 256 KiB parallel flash memory and a 74HCT08 logic IC. It does not require changes to the QX-11 motherboard.

### 15.1 Design files and schematics

The complete editable KiCad design is available in the [cartridge hardware directory](../kicad/qx11-cartridge/).

- [Electrical schematic (.kicad_sch)](../kicad/qx11-cartridge/qx11_cartridge.kicad_sch)
- [PCB layout (.kicad_pcb)](../kicad/qx11-cartridge/qx11_cartridge.kicad_pcb)
- [KiCad project (.kicad_pro)](../kicad/qx11-cartridge/qx11_cartridge.kicad_pro)
- [Custom schematic symbol library](../kicad/qx11-cartridge/QX11.kicad_sym)
- [PCB design rules](../kicad/qx11-cartridge/qx11_cartridge.kicad_dru)

The following tables are transcribed from the Revision F PCB netlist and schematic. Unknown connector signals are deliberately not assigned speculative functions.

### 15.2 Cartridge connector pinout

The interface has 40 contacts, arranged as 20 contacts on each side of the cartridge PCB, at 1.25 mm pitch. T denotes the top/component side (F.Cu); B denotes the bottom side (B.Cu). The numbers refer to the KiCad J1 footprint, not sequential 1–40 numbering. When viewed from the component side with the insertion edge downward, T1 is at the right and T20 at the left; B1 is directly opposite T1. Viewing the bottom face directly reverses the apparent left/right order.

| Contact | Top (T) | Bottom (B) |
|---:|---|---|
| 1 | +5 V | GND |
| 2 | A11 | A10 |
| 3 | A13 | A9 |
| 4 | A12 | A8 |
| 5 | A14 | A7 |
| 6 | A15 | A6 |
| 7 | A16 | A5 |
| 8 | Unknown | A4 |
| 9 | Unknown | A3 |
| 10 | Unknown | A2 |
| 11 | Unknown | A1 |
| 12 | Unknown | A0 |
| 13 | Unknown | D0 |
| 14 | Unknown | D1 |
| 15 | Unknown | D2 |
| 16 | /CART_AB_RD | D3 |
| 17 | /CART_CD_RD | D4 |
| 18 | Unknown | D5 |
| 19 | D7 | D6 |
| 20 | GND | +5 V |

**Important:** T3 and T4 are A13 and A12 respectively, not the numerical order one might expect. Power and ground are reversed at the two ends of the connector. Verify orientation and continuity with power disconnected before inserting a cartridge.

The interface exposes A0–A16, D0–D7, +5 V, ground and two active-low cartridge read-select signals. No write strobe has been identified for this design. Unknown contacts are brought to probe pads but are not used by the ROM circuit.

### 15.3 Address decoding and 256 KiB memory organization

Each read-select signal covers a 128 KiB physical address window. The two windows can be combined into one contiguous 256 KiB flash image.

| CPU physical address range | Active signal | Flash A17 | Flash image offsets |
|---|---|---:|---|
| A0000h–BFFFFh | /CART_AB_RD (T16) | 0 | 00000h–1FFFFh |
| C0000h–DFFFFh | /CART_CD_RD (T17) | 1 | 20000h–3FFFFh |

The motherboard supplies the decoded read strobes. A0–A16 connect directly to the corresponding flash address inputs. T16 also supplies flash A17. A single AND gate generates the combined active-low read enable:

```
/CART_ANY_RD = /CART_AB_RD AND /CART_CD_RD
FLASH_A17    = /CART_AB_RD
FLASH_/CE    = /CART_ANY_RD
FLASH_/OE    = /CART_ANY_RD
FLASH_/WE    = +5 V
```

| T16 (/AB) | T17 (/CD) | A17 | /CE and /OE | Result |
|---:|---:|---:|---:|---|
| 1 | 1 | 1 | 1 | Flash deselected; data bus high impedance |
| 0 | 1 | 0 | 0 | Lower 128 KiB |
| 1 | 0 | 1 | 0 | Upper 128 KiB |
| 0 | 0 | 0 | 0 | Not an intended motherboard decode state |

The 74HCT08 is an AND gate, not an OR gate: because the inputs are active low, either asserted read strobe enables the ROM. The flash is programmed externally; its write-enable pin is held high during operation.

```mermaid
flowchart LR
    ADDR["J1: A0–A16"] --> ROM["U1: SST39SF020A<br/>256 KiB (256K × 8)"]
    AB["T16: /CART_AB_RD"] --> A17["U1 pin 30: A17"]
    AB --> AND["U2A: 74HCT08 AND"]
    CD["T17: /CART_CD_RD"] --> AND
    AND --> EN["U1 pins 22 and 24: /CE and /OE"]
    A17 --> ROM
    EN --> ROM
    ROM --> DATA["J1: D0–D7"]
    PWR["+5 V"] --> WE["U1 pin 31: /WE"]
    WE --> ROM
```

This is a functional diagram; the linked KiCad schematic is the authoritative pin-level circuit.

### 15.4 Bill of materials

| Reference | Component | Value / function |
|---|---|---|
| U1 | Parallel flash, 32-pin DIP footprint | SST39SF020A pinout, 256 KiB (2 Mbit), 5 V |
| U2 | Quad two-input AND gate, DIP-14 | SN74HCT08N |
| R1 | Resistor | 10 kΩ, pull-up on /CART_ANY_RD |
| R2 | Resistor | 10 kΩ, pull-up on /CART_AB_RD |
| C1, C2 | Bypass capacitors | 100 nF each, across +5 V and GND |
| J1 | PCB edge contacts | 2 × 20, 1.25 mm pitch |
| J2, J3 | Probe pads | Top and bottom connector signals |
| J4 | Probe pads | D0–D7, +5 V, GND, combined read enable |
| H1–H4 | Mounting holes | 2.2 mm non-plated, M2 |

Use a flash device with the same pinout and compatible 5 V electrical characteristics; not every 32-pin EPROM or flash device is interchangeable.

### 15.5 Flash and logic IC wiring

| U1 pin | Signal | U1 pin | Signal |
|---:|---|---:|---|
| 1 | NC | 17 | D3 |
| 2 | A16 | 18 | D4 |
| 3 | A15 | 19 | D5 |
| 4 | A12 | 20 | D6 |
| 5 | A7 | 21 | D7 |
| 6 | A6 | 22 | /CE = /CART_ANY_RD |
| 7 | A5 | 23 | A10 |
| 8 | A4 | 24 | /OE = /CART_ANY_RD |
| 9 | A3 | 25 | A11 |
| 10 | A2 | 26 | A9 |
| 11 | A1 | 27 | A8 |
| 12 | A0 | 28 | A13 |
| 13 | D0 | 29 | A14 |
| 14 | D1 | 30 | A17 = /CART_AB_RD |
| 15 | D2 | 31 | /WE = +5 V |
| 16 | GND | 32 | +5 V |

U2 connections:

| Pins | Connection |
|---|---|
| 1 | /CART_AB_RD |
| 2 | /CART_CD_RD |
| 3 | /CART_ANY_RD |
| 7 | GND |
| 14 | +5 V |
| 4, 5, 9, 10, 12, 13 | GND (unused gate inputs) |
| 6, 8, 11 | Not connected (unused gate outputs) |

### 15.6 Mechanical design and revisions

| Property | Revision F |
|---|---|
| Overall PCB dimensions | 45 × 110 mm |
| Main body length | 95 mm |
| Centered connector tongue | 26 × 15 mm |
| PCB thickness | 1.0 mm |
| Contact pitch | 1.25 mm |
| Individual contact dimensions | 0.8 × 10.9 mm |
| Mounting | Four 2.2 mm non-plated holes |

Revision F replaces the earlier configurable design with fixed 256 KiB wiring, equivalent to Revision E JP1 and JP2 at 1–2 and JP3 and JP4 at 2–3, as recorded in the schematic. No configuration jumpers are required in Revision F.

### 15.7 Compatibility and use

- Program a 262,144-byte image externally. Place content intended for A0000h at file offset 00000h and content intended for C0000h at offset 20000h.
- A BIOS-recognized header can be placed at the appropriate mapped location as described in sections 2–5. The hardware mapping itself does not require a header.
- The cartridge occupies the entire A0000h–DFFFFh range when selected. Do not combine it with an ICRT/CGA or other expansion that responds to conflicting memory addresses.
- Insert and remove the cartridge only with the computer powered off.
- Check connector alignment, power continuity, and absence of shorts before first use. Poor edge contact can cause intermittent ROM reads or boot failures.

### 15.8 Validation status

An earlier assembled 256 KiB cartridge has successfully booted ELKS on real QX-11 hardware, demonstrating that the interface can bootstrap an alternate operating system rather than merely expose a DOS ROM filesystem. ROM-resident driver and Japanese character extension experiments have also demonstrated practical uses for the available ROM space.

The Revision F files document the fixed-wiring redesign. The successful prototype tests should not be taken as independent fabrication or electrical validation of every detail of Revision F. The unidentified connector signals and compatibility with other Epson models remain open research topics.

### 15.9 Original hardware photographs

[![QX-11 motherboard ROM cartridge connector area](https://github.com/pradavic-1972/epson-qx11-research/blob/main/Reverse%20Engineering/qx11_cartridge_connector.png)](https://github.com/pradavic-1972/epson-qx11-research/blob/main/Reverse%20Engineering/qx11_cartridge_connector.png)

[![QX-11 cartridge prototype inserted in connector](../photos/cartridge/20261125_164439.jpg)](../photos/cartridge/20261125_164439.jpg)

[Additional motherboard photographs](../photos/motherboard/README.md).
