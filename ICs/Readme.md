# 🔩 QX-11 Integrated Circuit Inventory

This page lists all the integrated circuits (ICs) identified on the Epson QX-11 motherboard, based on direct inspection and documentation.

See [the five gate arrays and Fujitsu's marking chart](../Reverse%20Engineering/gate-arrays.md#the-fujitsu-discovery) for board photos, evidence and confirmed cross-references from other Epson machines.

| Column Legend |
|---------------|
| **Part Number** – IC marking on the chip  
| **Manufacturer** – Chip maker or brand  
| **Function / Description** – Role in the system  
| **Package** – Physical chip format (e.g., DIP, QFP)  
| **Location / Notes** – Placement or additional info  

---

| Part Number                        | Description                                           |   Datasheet | QX-11 (Venus Board)   | QX-16 (APX Board)   | Equity I (Mars Board)   |
|:-----------------------------------|:------------------------------------------------------|------------:|:----------------------|:--------------------|:------------------------|
| [GAVEMR](../Reverse%20Engineering/gate-arrays.md#gavemr) (E01038EA) | DRAM timing, ROM selection and clock input |         nan | YES                   | NO                  | nan                     |
| HM50256                            | RAM                                                   |         nan | YES                   | YES                 | NO                      |
| [GAFDDC](../Reverse%20Engineering/gate-arrays.md#gafddc) (E01037EA) | Floppy drive interface to the µPD765A |         nan | YES                   | YES                 | YES                     |
| HA16642MF                          | Hitachi Read and Write Circuit for FDD                |         nan | YES                   | NO                  | YES                     |
| [GAVNIT](../Reverse%20Engineering/gate-arrays.md#gavnit) (E01045EA) | Interrupts, system timer and serial clocks |         nan | YES                   | ?                   | NO                      |
| [GAVNIO](../Reverse%20Engineering/gate-arrays.md#gavnio) (E01039EA) | Keyboard and shared peripheral I/O |         nan | YES                   | NO                  | NO                      |
| M27256 (EPSON M25140CA & M25141CA) | 32Kb EEPROM (64KB total ROM)                          |         nan | YES                   | YES                 | NO                      |
| 74HC373                            | Octal Transparent D-Type Latches                      |         nan | YES                   | YES                 | YES                     |
| SN76489                            | Programmable Sound Generator                          |         nan | YES                   | NO                  | NO                      |
| HD146818P                          | Realtime clock plur RAM                               |         nan | YES                   | YES                 | nan                     |
| 74ALS74                            | Dual Type Flip Flop                                   |         nan | YES                   | ?                   | ?                       |
| 40H004                             | Hex Inverter                                          |         nan | YES                   | nan                 | nan                     |
| 74HC27                             | Triple Input nor gates                                |         nan | YES                   | ?                   | ?                       |
| 74HC245                            | Octal bus transceiver                                 |         nan | YES                   | ?                   | ?                       |
| 74LS05                             | Hex inverter                                          |         nan | YES                   | ?                   | ?                       |
| SN74ALS02N                         | Quadruple NOR gates                                   |         nan | YES                   | ?                   | ?                       |
| 74HC00                             | Quad NAN gates                                        |         nan | YES                   | ?                   | ?                       |
| SN75189AN                          | Quadruple Line receivers                              |         nan | YES                   | ?                   | ?                       |
| 74LS541                            | Octal buffer and line driver                          |         nan | YES                   | ?                   | ?                       |
| D765AC                             | Single/Double Density Floppy-Disk Controller          |         nan | YES                   | YES                 | YES                     |
| MB3763                             | Bi-Directional motor driver                           |         nan | YES                   | ?                   | NO                      |
| IJM2903                            | Precision voltage comparator                          |         nan | YES                   | ?                   | NO                      |
| TL494C                             | PWM Controller                                        |         nan | YES                   | ?                   | NO                      |
| TC4584BP                           | Hex Schmitt Trigger                                   |         nan | YES                   | ?                   | ?                       |
| SED9421C0B                         | CMOS DATA SEPARATOR FOR FDD                           |         nan | YES                   | YES                 | YES                     |
| KCC 16.000                         | Crystal                                               |         nan | YES                   | nan                 | nan                     |
| KCC 14.31818                       | Crystal                                               |         nan | YES                   | ?                   | ?                       |
| 74LS188N                           | Line transmitter 300kbp RS-232                        |         nan | YES                   | ?                   | ?                       |
| [GAVDP](../Reverse%20Engineering/gate-arrays.md#gavdp) (E02032EA) | VRAM layout, raster output, scrolling and zoom |         nan | YES                   | NO                  | NO                      |
| HM48416                            | 4-bit Dynamic RAM (48KB VRAM)                         |         nan | YES                   | ?                   | ?                       |

---

📘 This list is subject to revision as more chips are identified or verified.  
If you have corrections, please [open an issue](https://github.com/your-repo/issues) or submit a pull request.
