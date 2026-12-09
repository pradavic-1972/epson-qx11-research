# Epson QC-11 — 科学朝日 (Kagaku Asahi), issue unverified

English translation and two original scans: an opening photograph page and printed **p. 43** of *科学朝日* (Kagaku Asahi / Science Asahi).

## Source and provenance

- Publication: **科学朝日**, published by 朝日新聞社 (Asahi Shimbun Company).
- Visible title/identifier: **QC-11 / エプソン** (QC-11 / Epson).
- Visible opening headline: **精密機器を得意とするエプソンが標準タイプの16ビット機をギリギリまで小型化した。MS-DOSはROMで供給**.
- Pages supplied: opening photograph page, with **no visible page number**, plus the text page with footer **科学朝日 43**. The opening page is not assigned an inferred number.
- **Issue date, volume, issue number, and author: unverified from these scans.** No cover, contents page, or colophon was supplied.
- Original uploads: `Scan 3.png` (opening) and `Scan 4.png` (p. 43), recovered from “Translate magazine articles”; preserved byte-for-byte.

## Read the article

- [English translation](translation.en.md).
- [Opening photograph page](scans/kagaku-asahi-qc11-opening.png).
- [Text page 43](scans/kagaku-asahi-qc11-p043.png).
- [SHA-256 manifest](SHA256SUMS).

![QC-11 opening photograph page](scans/kagaku-asahi-qc11-opening.png)

## Recovered conversation notes — leads, not verified issue identification

The earlier conversation **“New Epson QC-11 archival leads found”** (`6a79cf1a-b024-83ea-8e48-afd5139893be`) was recovered. It mentioned two candidate Asahi references:

1. “エプソンQC-11,” described there as June 1985, Vol. 45 No. 7, serial issue 533.
2. “COMPUTER新製品診断 コンパクトな16ビットパソコン エプソンQC-11,” described there as July 1985, Vol. 45 No. 8, serial issue 534.

Those date/number combinations are **claims in an earlier assistant response**, not independently verified bibliographic evidence. The same response explicitly said it had not inspected the original article pages. It linked the [CiNii journal record AN00036832](https://ci.nii.ac.jp/ncid/AN00036832), a [researcher's archive page](https://blog.osakana.net/archives/author/osakanataro/page/27), and [National Diet Library Digital Collections](https://dl.ndl.go.jp/). These links are retained as recovery leads, not citations proving this scan's issue date. Its notes about 256 KB RAM, Japanese MS-DOS 2.11 and optional Concurrent CP/M 3.1 are consistent with p. 43, but that alone does not establish the issue.

The opening photograph page is grouped with p. 43 according to the contributor's identification of the five scans as two articles. Page adjacency and the opening page's number are not independently established by visible pagination. A cover, contents page, or catalog record tied to these exact pages is still needed.

## Prototype and specification cautions

The writer explicitly tested a **development machine** and did not know the final shipping MS-DOS specification. Preserve these statements as period reporting:

- CPU: 8088 at **4.7 MHz**, versus **4.9152 MHz** in the [June ASCII report](../../ascii_jun1985/QC11_Article/README.md).
- RAM: **256 KB standard**, **512 KB maximum**, versus ASCII's 128 KB standard.
- PCjr compatibility is asserted in the opening and body; the ending nevertheless doubts that IBM software will actually run on the Japanese domestic model. The separate IBM card's Japanese availability is uncertain. These are not proof of compatibility of a production QC-11 or QX-11.
- The article describes RS-232C and RS-422 as provided; ASCII describes RS-422 as a planned option.
- Export direct modem and domestic kanji-ROM configurations are the writer's report, not an independently verified inventory.
- ROM-cartridge capacity is given as **256 KB with up to two ROMs**. This is not interchangeable with ASCII's separate system-ROM and ROM-file address-space figures.
- Japanese Concurrent CP/M 3.1 is described as separately purchased. This does not establish that it shipped or that a surviving copy has been recovered.

The left edge of p. 43 is tightly cropped, affecting a few character edges. The translation follows text that remains readable; uncertain wording is marked. No missing page or omitted passage has been invented.

## Dictionary-card cross-reference

Page 43 explicitly describes a **dictionary card**, apparently carrying dictionaries and first- and second-level kanji fonts. The rear photograph in the [June ASCII report](../../ascii_jun1985/QC11_Article/README.md#dictionary-rom-board-photographic-evidence-and-working-hypothesis) labels a **辞書ROMボード (“dictionary ROM board”)**, providing complementary photographic evidence for the card-based implementation. The contributor proposes VNS-KN as the likely card identification and operation analogous to the QC-10 MultiFont card. These are recorded as working hypotheses: neither the model designation nor the operational comparison is established by the supplied scans.

## Rights

Original article and photographs remain the property of their respective rights holders. Archival inclusion does not place the original magazine content under the repository's code or documentation license. Attribution or removal requests may be made through the [repository issues](https://github.com/pradavic-1972/epson-qx11-research/issues).
