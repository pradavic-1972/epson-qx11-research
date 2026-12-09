# Epson QC-11 — English translation

**Source:** ASCII, Vol. 9, No. 6, June 1985, ASCII EXPRESS / TESTING REPORT, pp. 129–131. [Source notes and original scans](README.md).

Translated from the supplied scans. Headings and paragraphs follow the article's reading order; the paragraph crossing from p. 130 to p. 131 is joined below. Square-bracketed comments are editorial. Period claims and inconsistencies are retained. KB/MB render the source's Kbytes/Mbytes without changing its numerical values. No absent text has been reconstructed.

## Page 129 — TESTING REPORT: EPSON QC-11

The opening page consists of photographs and component labels.

**Front-panel photograph:** ROM cartridge slot; 3.5-inch FDD; volume; PSG line output; joystick ports.

**Rear-panel photograph:** expansion slots; dictionary ROM board; power switch; mode switch; display connector; printer interface; RS-232C interface.

Other photographs show the complete system, the small monitor beside a floppy disk, and the full-size and compact keyboards. The footer reads “ASCII, Vol. 9, #6 June 1985”; page number 129.

## Page 130 — ASCII EXPRESS

Epson's new “QC-11,” developed under the code name “VENUS,” has been announced. As its name suggests, it occupies a position above the existing QC series. How much performance can its kanji capabilities, inherited from the QC-10, achieve with a 16-bit CPU?

Let us report on the newly announced QC-11.

### An MS-DOS machine in a compact package

First, look at the photographs. Nothing about the design is especially striking, but compared with recent computers, which have tended to become larger, it is exceptionally compact. It is finished in pale gray. The front panel has two 3.5-inch disk drives, one ROM-cassette slot, and joystick connectors.

The rear panel has printer, RS-232C, and CRT interfaces, together with space for six expansion boards. The keyboard connector is on the side of the main unit; because it is provided on only one side, the orientation is restricted when the main unit is stood vertically.

There is no cooling fan or similar provision, but heat dissipation seems satisfactory. However, expansion boards are fitted piggyback-style, and cooling with all boards installed has not yet been confirmed.

### Two keyboards supporting Japanese input

Two keyboards are available for the QC-11: a portable keyboard the same width as the main unit, and a full-size desktop keyboard with a numeric keypad at the right. The portable keyboard supports the numeric-key mode familiar from the HC series and is convenient for entering numbers. Key travel and weight feel good, but the portable keyboard's keys are spaced somewhat closely, so users accustomed to full-size keys may find it disconcerting.

In addition to the conventional JIS layout, the keyboard supports the “Touch 16” method also used on the HC-88; a switching key selects it. For Touch 16, see the special feature in the July 1984 issue. With Fujitsu adopting a thumb-shift keyboard for the FM-16β, NEC adopting a new roman-letter-to-kanji conversion keyboard for its word processors, and the announcement of the new JIS layout, keyboard developments are lively. It is impossible to declare one method best, but the variety of approaches broadens the choices and is welcome.

For this report, a Japanese keyboard was not available, so a QC-10 keyboard was used for Japanese input. A QC-10 keyboard can be used by connecting it with the desktop keyboard's cable. The final version will probably have some changes, such as its keyboard layout and the addition of dedicated Japanese-input keys.

### Hardware

Looking at the QC-11's board, the number of custom chips is striking. These custom chips serve as the memory controller, video controller, FD controller, and peripheral controllers, improving both space utilization and reliability.

The CPU is an 8088-2, clocked at 4.9152 MHz. Installed memory consists of 384 KB of system ROM, expandable to 1 MB; 64 KB of VRAM; and 128 KB of RAM, expandable to 512 KB. Having only 512 KB of RAM address space available may feel a little limiting when running today's increasingly large software, but should present no practical problem.

For external storage, in addition to the two 3.5-inch floppy drives housed in the main unit—720 KB per drive, with one drive supplied as standard—the existing TF-series drives and a hard disk are available as separate units. Whether these belong in the category of main storage is debatable, but ROM cartridges and ROM files using the internal ROM are also supported. These are ROM versions of the familiar RAM disk—naturally, read-only—with a maximum capacity of 2 MB including ROM cartridges. This method is familiar from the HC series; adopting ROM files makes starting frequently used applications very speedy.

The video circuitry is also simplified through custom chips. The video controller used provides a standard 640 × 400 resolution in monochrome mode and can enlarge any part of the screen at independent horizontal and vertical magnifications. In color mode, vertical resolution is halved to 200 dots, and eight colors can be displayed. Even in color mode, the video controller has a mode that writes all three banks simultaneously, allowing the screen to be displayed at a speed comparable to monochrome mode. [This sentence continues at the top of p. 131.]

This video controller also outputs synchronization signals compatible with NTSC and PAL/SECAM. With the optional RF modulator, a PAL/SECAM television can be used.

Other options scheduled for supply include an RS-422 card and an expansion RS-232C card.

### Photograph caption, p. 130

A system combining the 5-inch display and compact keyboard. It looks as though it could be carried on business in a slightly thick attaché case. It gives the impression of Epson demonstrating its handheld-computer expertise: even a personal computer can be made this small when Epson builds it.

### QC-11 basic specifications, p. 130

| Item | Specification printed in the table |
| --- | --- |
| CPU | i8088-2 |
| User RAM | 128 KB; maximum 512 KB |
| System ROM | 384 KB, including MS-DOS |
| Japanese display | JIS first- and second-level kanji fonts |
| Text | 80 × 25/20 lines; 40 × 25/20 lines |
| Graphics | 640 × 400 dots, monochrome; 640 × 200 dots, eight colors |
| Keyboard | Choice of two types: portable or desktop keyboard; JIS / Touch 16 |
| Auxiliary storage | 3.5-inch FD, 720 KB capacity, up to two internal drives |
| RS-232C | One built-in port |
| Printer | One built-in port, Centronics-compatible |
| CRT | Built-in interface, color and B/W |
| Clock | Year, month, date, day of week, hours, minutes, seconds; battery backup |
| Main-unit dimensions | 85 mm (H) × 320 mm (W) × 330 mm (D) |

## Page 131 — TESTING REPORT

### The first personal computer with MS-DOS ver. 2.0 in ROM

[The heading's “2.0” and its priority claim are reproduced as printed; the photographed boot screen says version 2.11.]

The QC-11 is fundamentally an MS-DOS machine. Because MS-DOS itself is built into a ROM disk, it starts almost instantly after the self-diagnostic program runs at power-on.

The distinguishing feature of this MS-DOS is kanji input supported at the BIOS level. This method is also used on machines such as the QC-10, but the improvement in CPU performance makes it easier to use. [The scan prints “BOIS” at the first occurrence; translated as BIOS.]

Kanji input by phrase conversion, reading conversion, radical conversion, stroke-count conversion, and kuten-code entry is supported at the BIOS level. Together with the built-in dictionary ROM, this permits fast kanji conversion. In addition to the built-in dictionary ROM, a learnable user dictionary can be prepared, allowing a dictionary suited to the application to be created.

There is nothing particularly novel about the Japanese-input methods, but that also means the machine provides mature methods of Japanese input.

As mentioned in the hardware section, because MS-DOS supports ROM files, it is also possible to start ROM files automatically. This feature allows the computer to be used as a machine dedicated to a particular application.

### How does this compact MS-DOS machine rate?

The QC-11 used by the editorial staff was a development prototype. At the time of writing, the only QC-11 applications were SuperCalc, a spreadsheet, and Tera [テラ], a Japanese word processor, so we will refrain from evaluating the software. However, with ROM cartridges the QC-11 can readily be made into a machine dedicated to a business application, and, depending on software support, a broad market can be envisaged.

An optional IBM card can also be installed in this machine, although its availability in Japan is undecided. Might it therefore be quite viable in the American market too? However, it has not been confirmed whether installing the IBM card makes it an IBM-compatible machine.

Arriving when the various manufacturers' MS-DOS machines are all coming onto the market, it can be called a well-made machine for using MS-DOS. In any event, whether this machine succeeds or fails still depends on its software. We would like to evaluate it once more when a shipping version arrives.

### Screen captions, p. 131

**Upper screen:** When system power is switched on, the internal boot loader starts, checks memory, and then starts MS-DOS. The QC-11 is the first to put MS-DOS in ROM, and the irritation associated with the time required to boot from a conventional floppy is entirely absent. [The historical priority statement is the magazine's claim. Visible English screen text includes “BIOS version 1.00,” “RAM checked … 384 KB OK,” “Microsoft MS-DOS version 2.11,” and “Command バージョン 2.11.” This photographed RAM result is preserved separately from the 128 KB standard-RAM specification.]

**Lower screen:** A document created in the OS's kanji-input mode. Kana-to-kanji conversion at OS level and the Japanese dictionary held in ROM make conversion immediate. Sentence conversion is also possible; with appropriate punctuation, even a long passage can be converted in one operation. Unfortunately, since the dictionary is supported in ROM, the standard dictionary has no learning function.

**Lower-screen demonstration text:** “ASCII Express editorial department / Epson QC-11”; “MS-DOS in ROM, built into a compact body”; “Four keyboards selectable according to use”; “ROM-disk capability makes rapid startup possible”; “Powerful Japanese-language processing capability.” [This tiny screen text describes four keyboard choices, whereas the body distinguishes two physical types and discusses layout alternatives; the difference is retained. The small status-line text is not transcribed where it cannot be read securely.]

### QC-11 block diagram, p. 131

The original diagram is preserved in the scan. Its readable labels are translated below; this is a label transcription, not a new electrical schematic or an endorsement of the printed capacities.

| Group | Labels |
| --- | --- |
| Processor and control | CPU 8088-2; peripheral controller (two blocks); memory controller; video controller; I/F |
| Memory | ROM (two blocks), maximum 1 MB; DRAM “64KB or 256KB × 8” (two blocks), maximum 512 KB; “16K × 4 bit × 6 / VRAM 48 KB” |
| Expansion | Option-slot connectors; ROM-cartridge connector; IBM-card connector |
| External I/O | RS-232C connector; RS-422 connector; Centronics connector; joystick connectors 1 and 2; keyboard connector; speaker connector; cassette connector; floppy-disk connectors |
| Sound and clock | AMP.; PSG 76489; RTC HD146818 |
| Disk circuitry | READ AMP. HD16642; VFO SED 9421CDB; FDC μPD 765AC; a separate FDC block; DIP SW, eight positions |
| Display | CRT connector; RF-modulator connector |
| Power | Regulator / detector; power connector; +5, +12, −12, PDA, PDB; ground |
| Legend | Yellow marking: external I/F connector |

The diagram's 48 KB VRAM conflicts with the body's 64 KB. The DRAM labels are reproduced as printed rather than silently converting their units. Small component designations should be checked against the full-resolution scan before use in hardware work.
