# Epson QC-11 — ASCII EXPRESS testing report, June 1985

An English translation and the three original scans of the early QC-11 development-machine report.

## Source and provenance

- Publication: **ASCII**, Japan; section **ASCII EXPRESS — TESTING REPORT**.
- Printed identification: **Vol. 9, No. 6, June 1985**, visible at the foot of p. 129 and repeated on p. 130.
- Pages: **129–131**. Title on the opening page: **EPSON QC-11**.
- No individual author is identified on these supplied pages.
- Supplied by the repository contributor in the conversation “Translate magazine articles”; all three PNGs are preserved byte-for-byte.
- The original upload called this August. The printed June identification takes precedence. The existing [August article](../../ascii_aug1985/QC11_Article/README.md) is a separate follow-up, whose archived translation explicitly refers back to June's ASCII EXPRESS report; it has not been replaced or merged with this report.

## Read the article

- [English translation](translation.en.md), including photo labels, captions, specification table, and block-diagram labels.
- [Page 129 — photographs](scans/ascii-1985-06-p129.png) (original upload: `Scan 2.png`).
- [Page 130 — report and specifications](scans/ascii-1985-06-p130.png) (original upload: `Scan.png`).
- [Page 131 — continuation and block diagram](scans/ascii-1985-06-p131.png) (original upload: `Scan 1.png`).
- [SHA-256 manifest](SHA256SUMS).

![ASCII EXPRESS, June 1985, p. 129](scans/ascii-1985-06-p129.png)

## Evidence boundaries

This is a **prototype report**, not a verified specification for every production QC-11 or export QX-11. The reviewers lacked the Japanese QC-11 keyboard and used a QC-10 keyboard for Japanese input. They deferred software evaluation and wanted to test a shipping machine later.

| Point | What this report actually says |
| --- | --- |
| CPU clock | 4.9152 MHz, 8088-2 |
| Standard RAM | 128 KB, expandable to 512 KB |
| VRAM discrepancy | Body text: 64 KB; block diagram: 48 KB, organized as 16K × 4 bits × 6 |
| ROM | System ROM 384 KB, expandable to 1 MB; the separate ROM-file discussion gives a 2 MB maximum including cartridges |
| DOS version | Section heading says MS-DOS ver. 2.0; photographed startup screen says Microsoft MS-DOS version 2.11 |
| IBM compatibility | Optional IBM card; Japanese availability undecided; compatibility with that card explicitly not confirmed |
| Dictionary learning | Fixed standard ROM dictionary does not learn; a separate learnable user dictionary can be created |
| Japanese keyboard | Final layout and dedicated Japanese-input keys were still expected to change |

The [Asahi article](../../asahi_issue-unverified/QC11_Article/README.md) reports different RAM and clock figures and stronger PCjr compatibility language. Those statements are preserved independently, not silently reconciled.

## Rights

Original article, photographs, and diagrams remain the property of their respective rights holders. Their inclusion in this research archive does not place the original magazine content under the repository's code or documentation license. Attribution or removal requests may be made through the [repository issues](https://github.com/pradavic-1972/epson-qx11-research/issues).
