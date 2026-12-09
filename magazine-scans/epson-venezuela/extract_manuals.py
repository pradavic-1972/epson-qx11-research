#!/usr/bin/env python3
"""Extract the three EPSON Venezuela manual archives without changing scan bytes."""
import json
import shutil
import subprocess
import tempfile
from pathlib import Path
from urllib.parse import quote

ROOT = Path(__file__).resolve().parent
MANUALS = json.loads(r'''[
  {
    "slug": "manual-de-usuario",
    "title": "Manual de Usuario",
    "archive": "Manual de Usuario.rar",
    "folder": "Manual de Usuario",
    "files": [
      "0.png",
      "1.png",
      "2.png",
      "3.png",
      "4.png",
      "5.png",
      "6.png",
      "7.png",
      "8.png",
      "9.png",
      "10.png",
      "11.png",
      "12.png",
      "13.png",
      "14.png",
      "15.png",
      "16.png",
      "17.png",
      "18.png"
    ]
  },
  {
    "slug": "ms-dos",
    "title": "MS-DOS",
    "archive": "MSDOS.rar",
    "folder": "MSDOS",
    "files": [
      "Caratula.png",
      "p1.png",
      "p2.png",
      "p3.png",
      "p4.png",
      "p5.png",
      "p6.png",
      "p7.png",
      "p8.png",
      "p9.png",
      "p10.png",
      "p12.png",
      "p13.png",
      "p14.png",
      "p15.png",
      "p16.png",
      "p17.png",
      "p18.png",
      "p19.png",
      "p20.png",
      "p21.png"
    ],
    "note": "The archive has no `p11.png`. This is a filename gap, not proof of a missing printed page; the scans have not yet been visually checked."
  },
  {
    "slug": "gw-basic",
    "title": "GW-BASIC",
    "archive": "GWBASIC.rar",
    "folder": "GWBASIC",
    "files": [
      "p0.png",
      "p1.png",
      "p2.png",
      "p3.png",
      "p4.png",
      "p5.png",
      "p6.png",
      "p7.png",
      "p8.png",
      "p9.png",
      "p10.png",
      "p11.png",
      "p12.png",
      "p13.png",
      "p14.png",
      "p15.png",
      "p16.png",
      "p17.png",
      "p18.png",
      "p19.png"
    ]
  }
]''')

def extract(archive, target):
    unrar = shutil.which("unrar")
    seven = shutil.which("7zz") or shutil.which("7z")
    if unrar:
        cmd = [unrar, "x", "-o-", "-p-", str(archive), str(target) + "/"]
    elif seven:
        cmd = [seven, "x", "-aos", "-o" + str(target), str(archive)]
    else:
        raise SystemExit("Install unrar or 7-Zip (7zz/7z) first.")
    subprocess.run(cmd, check=True)

def main():
    # Validate every archive in a temporary directory before copying any scans.
    with tempfile.TemporaryDirectory(prefix="qx11-manuals-") as tmp:
        temp = Path(tmp)
        for manual in MANUALS:
            target = temp / manual["slug"]
            target.mkdir()
            extract(ROOT.parent / manual["archive"], target)
            directory = target / manual["folder"]
            expected = set(manual["files"])
            actual = {p.name for p in directory.iterdir() if p.is_file()}
            if expected != actual:
                raise SystemExit(f"{manual['title']}: expected filenames differ; missing={expected-actual}, extra={actual-expected}")
            for name in expected:
                with (directory / name).open("rb") as scan:
                    if scan.read(8) != b"\x89PNG\r\n\x1a\n":
                        raise SystemExit(f"Invalid PNG signature: {directory / name}")
        for manual in MANUALS:
            folder = ROOT / manual["slug"]
            scans = folder / "scans"
            scans.mkdir(exist_ok=True)
            src = temp / manual["slug"] / manual["folder"]
            for name in manual["files"]:
                shutil.copyfile(src / name, scans / name)
            lines = [
                "# " + manual["title"],
                "",
                "[EPSON Venezuela documentation index](../README.md)",
                "",
                "Original archive: [" + manual["archive"] + "](../../" + quote(manual["archive"]) + ").",
                "",
                "Original PNG files extracted without image conversion. Order is inferred from filenames; printed pagination and completeness have not been visually verified.",
                "",
            ]
            if manual.get("note"):
                lines += [manual["note"], ""]
            lines += ["## Scans", "", "| Sequence | Original scan |", "| ---: | --- |"]
            for n, name in enumerate(manual["files"], 1):
                lines.append(f"| {n} | [{name}](scans/{quote(name)}) |")
            (folder / "README.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
            print(f"{manual['title']}: extracted {len(manual['files'])} PNG files")
    print("Review printed pagination and the MS-DOS filename gap before committing.")

if __name__ == "__main__":
    main()
