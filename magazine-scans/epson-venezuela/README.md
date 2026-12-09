# EPSON Venezuela — QX-11 manuals

This collection catalogs the Spanish-language manuals supplied as RAR archives in the research repository. Document names are based on archive and internal directory names; printed titles, edition dates, page numbers, and completeness remain unverified.

| Manual | PNG scans in source archive |
| --- | ---: |
| [Manual de Usuario](manual-de-usuario/README.md) | 19 |
| [MS-DOS](ms-dos/README.md) | 21 |
| [GW-BASIC](gw-basic/README.md) | 20 |

The original RAR files are retained unchanged. The archive headers have been inventoried, but the individual images have **not yet been extracted or visually reviewed**. The proposed order is numerical by scan filename, with the MS-DOS cover first. The MS-DOS source has no `p11.png`.

## Extract and assemble

From a local checkout of this repository, install either UnRAR or 7-Zip (on macOS, for example, `brew install unrar` or `brew install sevenzip`). Run:

```sh
python3 magazine-scans/epson-venezuela/extract_manuals.py
```

The script verifies the expected PNG filenames, copies the original image bytes to each manual's `scans/` folder, and replaces the provisional index with a linked scan list. It does not edit or remove the original archives, alter image quality, or automatically commit anything. Review the visual sequence and the MS-DOS filename gap before committing the results.

## Related publications

- [EPSONoticias No. 3 (RAR)](../EPSONoticias3.rar)
- [EPSONoticias No. 5 (RAR)](../EPSONoticias5.rar)

These two newsletters are separate from the three manual archives. Their contents have not been inventoried here.

Original document copyrights remain with their respective rights holders.
