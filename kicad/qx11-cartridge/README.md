# QX-11 cartridge — Revision GB

Derived from Rev F (947290ec7a0393b82cc8407f666dcf3f5395125e). This branch preserves main unchanged.

- 40 connector fingers, 1.27 mm pitch, 0.95 mm width, 10.9 mm length, centered on the original 26 x 15 mm tongue.
- 45 x 110 mm board, nominal thickness 1.0 mm. T/B connector pad sides, numbering and all pad nets preserved.
- 256 KiB SST39SF020A / 32-pin OneROM, original 74HCT08, 100 nF capacitors and pull-up footprints retained. R1 optional, R2 retained. No reset circuit.
- U1, U2, R1, R2, C1, C2 placed on the reverse side with mirrored footprint coordinates; diagnostic pads remain on their original faces. Only the connector-to-probe fanout is retained. Main routing must be completed before manufacture.

## Validation status

Programmatic checks: 40 J1 fingers updated, 40 trace endpoints adjusted, pad numbers and net IDs/names preserved, board outline unchanged. KiCad ERC, DRC, component-side visual review, connector pitch measurement and fabrication clearance checks are pending. **Not released for manufacturing.**
