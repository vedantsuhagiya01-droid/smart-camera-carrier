# altium_library.md — Symbols & Footprints
## Smart Camera Carrier Board

---

## Components requiring custom library parts

| Ref | Part | Symbol source | Footprint source | 3D model source |
|-----|------|--------------|-----------------|-----------------|
| U1 | OV5640 CSP | Create from scratch | Create from scratch (CSP) | Not available — create box model |
| U2 | STM32H743VIT6 | STM32 official .IntLib or create | LQFP-100 from IPC wizard | GrabCAD or ST model portal |
| U3 | USB3300-EZK-TR | Create from scratch | QFN-32 from IPC wizard | Microchip website |
| J1 | USB4085-GF-A | GCT datasheet | GCT downloads (PCB footprint PDF p.3) | GCT 3D downloads |
| J2 | FTSH-105-01-F-DV-K | Samtec .IntLib | Samtec website (free) | Samtec 3D library |
| J4 | FH12A-24S-0.5SH(55) | Hirose datasheet | Hirose online (free PCB data) | Hirose website |
| RING | M12 S-mount ring | Mechanical symbol | Create from ring outline | AliExpress supplier drawing |

All other parts (passives, BSS138, AP2112K, TLV70015, PCA9306, SN74LVC1T45,
SRR4028 inductor) are available in **Altium's online component search** (Nexar / Octopart).
Download from the Manufacturer Part Search panel before starting.

---

## Footprint Dimensions (IPC-7351B Nominal)

### U1 — OV5640 CSP

OmniVision OV5640 chip-scale package (from OV5640 CSP package spec, rev 2.0):

| Parameter | Value |
|-----------|-------|
| Body size | 4.224 × 4.224 mm |
| Pad pitch | 0.500 mm |
| Pad layout | 9 × 9 grid (81 balls), corner balls removed → 60 total |
| Ball diameter | 0.28 mm nominal |
| Pad diameter (PCB) | 0.28 mm SMD pad (IPC-7351B CSP-N) |
| Courtyard | 4.724 × 4.724 mm (body + 0.25 mm) |
| Optical axis | Centre of pad array |
| Sensor window keep-out | 2.0 × 1.5 mm centred — no silkscreen, no copper, no vias |

> The exact ball map (A1–J9 grid) is in the OmniVision CSP package document.
> Request from your OV5640 distributor or find in ArduCam schematic PDFs.
> Do NOT guess ball connections — verify with the document.

Footprint creation steps in Altium:
1. IPC Compliant Footprint Wizard → CSP → enter above dimensions
2. Remove courtyard silk inside optical window
3. Add "SENSOR_WINDOW" keepout layer region (Mech layer 15 recommended)
4. Place Pin 1 marker (ball A1) at bottom-left when viewed from top

---

### U2 — STM32H743VIT6 LQFP-100

IPC-7351B QFP nominal for 0.5 mm pitch, 14 × 14 mm body:

| Parameter | Value |
|-----------|-------|
| Body | 14 × 14 mm |
| Lead pitch | 0.500 mm |
| Lead count | 25 per side × 4 sides = 100 |
| Pad length | 1.5 mm |
| Pad width | 0.25 mm |
| Pad centre (from body edge) | 1.0 mm stand-off + 0.5 × pad_length = 1.75 mm from centre |
| Overall footprint span | 14 + 2 × 1.75 = 17.5 mm |
| Courtyard | 18.5 × 18.5 mm |
| Paste reduction | 25% (avoid bridging on 0.5 mm pitch) |

Source: ST offers Altium footprint files via **MySTM32CubeMX** library export or
**STM32CubeMX → Board Editor**. This is the fastest route.

---

### U3 — USB3300-EZK QFN-32

Microchip USB3300 QFN-32 (5 × 5 mm, 0.5 mm pitch per datasheet p.47):

| Parameter | Value |
|-----------|-------|
| Body | 5 × 5 mm |
| Pitch | 0.5 mm |
| Pad count | 32 peripheral + 1 exposed pad |
| Peripheral pad | 0.25 × 0.75 mm |
| Exposed pad (EP) | 3.7 × 3.7 mm — connect to GND, add 9 thermal vias 0.3/0.5 mm |
| Courtyard | 5.5 × 5.5 mm |

---

### J1 — GCT USB4085-GF-A (USB-C)

From GCT datasheet footprint drawing (p.3):

| Parameter | Value |
|-----------|-------|
| Overall body | 8.94 × 7.36 mm |
| D+/D− signal pads | 0.35 × 1.25 mm, pitch 0.5 mm |
| Shield/mounting tabs | 1.6 × 2.0 mm SMD, 4 corners |
| VBUS pad | 0.6 × 1.25 mm |
| CC1/CC2 pads | 0.35 × 1.25 mm |
| Courtyard | 9.5 × 8.0 mm |

> Download the exact Altium footprint from GCT website:
> gct.co → Products → USB → USB4085 → Downloads → "PCB Footprint"

---

### J2 — FTSH-105-01-F-DV-K (10-pin SWD)

Samtec FTSH-105: 2 × 5, 1.27 mm pitch:

| Parameter | Value |
|-----------|-------|
| Pad pitch | 1.27 mm |
| Pad size | 0.76 × 1.27 mm |
| Row spacing | 1.27 mm |
| Overall courtyard | 7.0 × 3.8 mm |

Download from **Samtec online library** (samtec.com → Library → search FTSH-105) —
Samtec provides free Altium `.zip` files with verified footprints and 3D models.

---

### J4 — Hirose FH12A-24S-0.5SH(55) (FPC, optional)

| Parameter | Value |
|-----------|-------|
| Contact pitch | 0.5 mm |
| Contact count | 24 |
| Contact pad | 0.25 × 1.6 mm |
| Mounting lug | 1.2 × 1.8 mm × 2 |
| Actuator keep-out | 2.5 mm from body front edge |
| Overall courtyard | 14.9 × 5.0 mm |

Download: **Hirose website → Products → FH12A → Library Data** (Altium format available).

---

### RING — M12 S-Mount Mechanical Footprint

This is a **mechanical component**, not electrical:

| Parameter | Value |
|-----------|-------|
| Thread outer diameter | 12 mm |
| PCB hole (for lens tube) | 9.0 mm (round cutout) |
| Mounting holes | 4× M2 at 14 mm circle dia, or 2× M2 at ±7 mm from centre |
| Keep-out around hole | 6 mm radius from centre — no copper, no vias |
| Silk reference mark | "M12 LENS" with centre cross |

Create as a PCB mechanical component:
1. New footprint → no pads
2. Place circular cutout on Board Cutout layer (diameter 9.0 mm)
3. Place 4× drill holes (2.2 mm dia) for M2 screws on Mechanical 1 layer
4. Place keepout region (circle, radius 6 mm) on all layers
5. Courtyard: 14 × 14 mm square

---

## Where to Source 3D Models

| Component | Source | Notes |
|-----------|--------|-------|
| STM32H743VIT6 | ST Microelectronics 3D model portal → search STM32H743VI | Download `.step` |
| USB3300-EZK | Microchip website → USB3300 → Documentation → Package | `.step` available |
| USB4085-GF-A | GCT website → USB4085 → 3D model | `.step` available |
| FTSH-105 | Samtec library → `.step` included in zip | — |
| FH12A-24S | Hirose website → 3D data download | — |
| BSS138, AP2112K, etc. | **GrabCAD** search by package (SOT-23, SOT-25) | Use generic package model |
| OV5640 CSP | Not publicly available — model a flat box: 4.224 × 4.224 × 0.8 mm | Sufficient for 3D clearance check |
| M12 ring | **GrabCAD** search "M12 S-mount" — multiple models available | Verify OD/ID dimensions |

---

## Symbol Creation Notes

### OV5640 Symbol

Organise pins into functional groups on the symbol:

| Group | Pins |
|-------|------|
| Power | AVDD (×2), DOVDD (×2), DVDD (×2), AGND (×3), DGND (×3) |
| DVPI output | PCLK, HREF, VSYNC, D0–D9 |
| Clock | XCLK |
| SCCB | SIO_C, SIO_D |
| Control | PWDN, RESETB |
| Strobe | STROBE |

Put power pins on top/bottom edges. Put DVPI signals on left (towards MCU).
Use pin length 200 mil. Body size: 600 × 800 mil minimum to fit all pins clearly.

### STM32H743VIT6 Symbol

Use a **multi-part symbol** (8 parts) grouped by port:

| Part | Ports |
|------|-------|
| A | PA0–PA15 |
| B | PB0–PB15 |
| C | PC0–PC15 |
| D | PD0–PD15 |
| E | PE0–PE15 |
| F | Power pins (VDD×4, VDDA, VBAT, VCAP1, VCAP2, VREF+, GND×N) |
| G | Special: NRST, BOOT0, BYPASS_REG |
| H | PH0–PH1 (HSE), remaining PH/PI |

This keeps the symbol manageable. Each GPIO pin should show its primary AF in the
pin name field (e.g., "PA6 / DCMI_PIXCLK / AF13").
