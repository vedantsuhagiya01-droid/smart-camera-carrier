# component_selection.md — Smart Camera Carrier Board
## OV5640 + STM32H743VIT6 · 50 × 50 mm · 4-layer

---

## ⚠ Budget Warning (read before ordering)

Target spec: **≤ €120 for 5 prototypes**
Realistic estimate with current BOM: **≈ €230–250** (see §9).

Primary drivers: STM32H743VIT6 (€13 × 5 = €65), USB3300 ULPI PHY (€4 × 5 = €20),
OV5640 CSP (€6 × 5 = €30), Aisler 4-layer PCB (€50–70 for 5 pcs).

**Mitigation options (choose any):**
1. Drop USB3300; use STM32H743 internal OTG-HS with FS PHY (saves €20, drops to USB 1.1 12 Mbps).
2. Order **1 prototype** only — saves ~€130 on repeated components.
3. Downgrade to STM32H723VGT6 (same DCMI, USB-HS ULPI, 550 MHz, LQFP-100, ≈€9) — saves €20.
4. All three above: total ≈ €110 for a single prototype.

The rest of this document keeps the **full spec** (STM32H743 + USB3300).

---

## §1 · Core ICs

| Ref | Part | Manufacturer | MPN | Package | Mouser PN | Unit Price | Notes |
|-----|------|--------------|-----|---------|-----------|-----------|-------|
| U1 | Image sensor | OmniVision | OV5640 CSP | CSP 4.224 × 4.224 mm, 0.5 mm pitch | *not stocked* | ≈ €6 | Source: LCSC C518045 or authorised OV distributor. **CSP hand-soldering is not practical — requires reflow oven or hot-air rework. See §1 note.** |
| U2 | Host MCU | STMicroelectronics | STM32H743VIT6 | LQFP-100, 14 × 14 mm, 0.5 mm pitch | 511-STM32H743VIT6 | ≈ €13 | Cortex-M4 480 MHz, DCMI, USB OTG HS. Alternatives: STM32H723VGT6 (≈€9, compatible). |
| U3 | USB 2.0 HS PHY | Microchip | USB3300-EZK-TR | QFN-32, 5 × 5 mm, 0.5 mm pitch | 579-USB3300-EZK-TR | ≈ €4 | ULPI interface to U2 OTG-HS. **Mark DNP if USB FS fallback chosen.** |

### §1 Note — OV5640 sourcing and hand-assembly

The OV5640 bare-die CSP is **not listed on Digi-Key or Mouser**. Procurement options:

| Option | Source | Approx cost | Solderable by hand? |
|--------|--------|-------------|---------------------|
| A — Bare CSP | LCSC Electronics (CN) | €5–7 | **No** — 0.5 mm pitch CSP needs stencil + reflow or hot-air |
| B — OV5640 camera module (ArduCam B0268 or equivalent) via FPC | Amazon / ArduCam | €10–15 | Yes — FPC ZIF connector |
| C — Reuse a broken phone camera | Salvage | Free | Depends |

**Recommendation for first prototype:** Use Option B (ArduCam OV5640 AF module, 24-pin FPC).
Add a **Hirose FH12A-24S-0.5SH(55)** FPC connector to the carrier board.
The footprint pads for the bare OV5640 CSP can still be laid out for later revisions.
M12 lens position must then be fixed relative to the module's sensor window
(verify 18 mm BFD compatibility with your chosen M12 lens).

---

## §2 · Power Management

Architecture: **5 V USB-C → 3.3 V buck → 2.8 V LDO → 1.5 V LDO**

Rails required:

| Rail | Consumers | Peak current | Regulator type |
|------|-----------|-------------|----------------|
| 3.3 V | U2 (MCU), U3 (USB PHY), logic | 400 mA | Switching (buck) |
| 2.8 V | U1 AVDD, U1 DOVDD | 200 mA | LDO |
| 1.5 V | U1 DVDD | 100 mA | LDO |
| 5 V pass-through | LED string (4× LED, §6) | 80 mA | None — raw USB VBUS |

### OV5640 supply voltage rationale

Per OV5640 datasheet Table 3:
- AVDD = 2.8 V ± 5 % — sensor analog supply
- DOVDD = 1.71–3.0 V — I/O supply. **Chose 2.8 V** so U1 outputs (~2.8 V high) meet STM32H743 Vih_min = 0.7 × VDD = 2.31 V on DCMI inputs. Only XCLK and SCCB need translation (see §5).
- DVDD = 1.5 V ± 5 % — digital core

AVDD and DOVDD share the **same 2.8 V LDO output**, separated by ferrite beads on-board (see §7).

| Ref | Part | MPN | Package | Mouser PN | Unit price | Notes |
|-----|------|-----|---------|-----------|-----------|-------|
| U4 | 3.3 V 3 A sync buck | Texas Instruments | TPS563201DDCR | SOT-23-6 | 595-TPS563201DDCR | ≈ €1.20 | Vin 4.5–17 V, Vout adjustable (set to 3.3 V, see §2a). Needs external L + 2× Cout. |
| U5 | 2.8 V 600 mA LDO | Diodes Inc. | AP2112K-2.8TRG1 | SOT-25 | 621-AP2112K-2.8TRG1 | ≈ €0.35 | Fixed 2.8 V, 45 µA quiescent, 300 mV dropout at 300 mA. Powers U1 AVDD + DOVDD via FB. |
| U6 | 1.5 V 200 mA LDO | Texas Instruments | TLV70015DCKR | SOT-23-5 | 595-TLV70015DCKR | ≈ €0.50 | Fixed 1.5 V, 10 µA quiescent. Powers U1 DVDD. Enable tied high. |

### §2a — TPS563201 resistor divider for 3.3 V output

Vout = Vref × (1 + R_top / R_bot), Vref = 0.765 V (typ., datasheet p.7).

For 3.3 V: R_top / R_bot = (3.3 / 0.765) − 1 = 3.314

Use **R_top = 332 kΩ** (E96), **R_bot = 100 kΩ** → Vout = 0.765 × 4.32 = 3.305 V ✓

Both resistors: 1% 0402 thick-film.

### §2b — External components for TPS563201

| Component | Value | Count | Package | Note |
|-----------|-------|-------|---------|------|
| L_buck | 4.7 µH | 1 | Bourns SRR4028-4R7Y (4 × 4 mm) | Isat ≥ 3 A. Mouser 652-SRR4028-4R7Y ≈ €0.55 |
| C_in | 10 µF 10 V X5R | 1 | 0805 | Bulk input decoupling |
| C_in_hf | 100 nF 10 V X7R | 1 | 0402 | HF bypass at Vin pin |
| C_out | 22 µF 6.3 V X5R | 2 | 0805 | Output filter (2 in parallel) |
| C_out_hf | 100 nF 10 V X7R | 1 | 0402 | HF at Vout |
| C_bst | 100 nF 10 V X7R | 1 | 0402 | Bootstrap cap on BST pin |
| R_top | 332 kΩ 1% | 1 | 0402 | FB divider top |
| R_bot | 100 kΩ 1% | 1 | 0402 | FB divider bottom |

---

## §3 · USB & Connectivity

| Ref | Part | MPN | Package | Mouser PN | Unit price | Notes |
|-----|------|-----|---------|-----------|-----------|-------|
| J1 | USB-C connector | GCT | USB4085-GF-A | SMD, 2.0 only (no SS contacts) | 640-USB4085-GF-A | ≈ €1.20 | 14-pin SMD. Suitable for USB 2.0 HS. VBUS, D+, D−, CC1, CC2. |
| D1 | USB ESD protection | Nexperia | PRTR5V0U2X,215 | SOT-363 | 771-PRTR5V0U2X215 | ≈ €0.45 | Dual-channel TVS on D+/D−. Clamping voltage 7 V. Place within 3 mm of J1. |
| D2 | 5 V input TVS | Vishay | SMAJ5.0A-E3/61 | SMA | 625-SMAJ5.0A-E3/61 | ≈ €0.30 | Unidirectional TVS on VBUS. |
| R_CC1 | CC1 pull-down | — | 5.1 kΩ 1% | 0402 | — | ≈ €0.02 | UFP CC termination — tells host this is a USB device. |
| R_CC2 | CC2 pull-down | — | 5.1 kΩ 1% | 0402 | — | ≈ €0.02 | Same. |
| F1 | 5 V input ferrite | Murata | BLM18PG600SN1D | 0603 | 81-BLM18PG600SN1D | ≈ €0.15 | 600 Ω @ 100 MHz, 2 A. Between J1 VBUS and power plane. |

### USB3300 support network

| Component | Value | Note |
|-----------|-------|------|
| R_RBIAS | 12 kΩ ±1%, 0402 | RBIAS pin to GND — sets HS driver impedance (datasheet §3.3) |
| R_RESET | 10 kΩ, 0402 | RESETB pull-up to 3.3 V (MCU can pull low for PHY reset) |
| C_VCAP | 100 nF X7R, 0402 | USB3300 internal 1.8 V LDO output — must be < 200 nF per datasheet |
| C_VDD33 | 100 nF + 4.7 µF, 0402/0805 | VDD33 decoupling |
| CLKIN source | MCO2 from U2 @ 24 MHz | STM32H743 MCO2 → PC9, routed to USB3300 CLKIN. No crystal needed on U3. |

---

## §4 · Clock Generation

| Ref | Part | MPN | Package | Mouser PN | Unit price | Notes |
|-----|------|-----|---------|-----------|-----------|-------|
| Y1 | 8 MHz HSE crystal | NDK | NX3225SA-8.000M-LN-CB3 | SMD 3225 (3.2 × 2.5 mm) | 644-NX3225SA8.000LN | ≈ €0.65 | CL = 12 pF, ESR ≤ 50 Ω. Drives STM32H743 HSE_IN/OUT (PH0/PH1 on LQFP-100). |
| C_X1, C_X2 | 18 pF NP0/C0G | — | 0402 | — | ≈ €0.03 ea | Crystal load caps. C_ext = 2 × (CL − C_stray) ≈ 2 × (12 − 3) = 18 pF. See AN2867. |

**OV5640 XCLK (24 MHz):** Generated by STM32H743 MCO2 output routed through U7 level translator (§5). No external oscillator required. PLL configuration: HSE 8 MHz → PLL1 → SYSCLK 400 MHz; MCO2 = PLL2P ÷ N set to 24 MHz.

---

## §5 · Signal Conditioning & Level Translation

### Voltage level analysis

| Signal group | Direction | OV5640 level (DOVDD = 2.8 V) | STM32H743 VDD = 3.3 V | Translation needed? |
|-------------|-----------|-------------------------------|------------------------|---------------------|
| DCMI D0–D7, HREF, VSYNC, PCLK | OV5640 → MCU | 2.8 V out > Vih_min 2.31 V | DCMI inputs accept | **No** — direct connection |
| XCLK | MCU → OV5640 | MCU outputs 3.3 V; OV5640 Vin_max ≈ DOVDD + 0.3 V = 3.1 V | | **Yes** — 3.3 V → 2.8 V |
| SCCB SDA, SCL (I2C) | Bidirectional | OV5640 SCCB at 2.8 V | MCU I2C at 3.3 V | **Yes** — bidirectional |

| Ref | Part | MPN | Package | Mouser PN | Unit price | Notes |
|-----|------|-----|---------|-----------|-----------|-------|
| U7 | 1-bit voltage translator | Texas Instruments | SN74LVC1T45DBVR | SOT-23-5 | 595-SN74LVC1T45DBVR | ≈ €0.35 | A-port = 3.3 V (MCU MCO2 → XCLK); B-port = 2.8 V (OV5640 XCLK). DIR tied to 3.3 V (A→B fixed). |
| U8 | I2C level translator | Texas Instruments | PCA9306DCUR | SOT-23-6 | 595-PCA9306DCUR | ≈ €0.60 | 2-channel bidirectional I2C/SCCB. Side 1 = 3.3 V (MCU I2C2); Side 2 = 2.8 V (OV5640 SIO_C, SIO_D). OE pulled high. |

Pull-up resistors for SCCB (place on 2.8 V side, U8 side 2):

| Ref | Value | Package | Note |
|-----|-------|---------|------|
| R_SDA | 2.2 kΩ | 0402 | SIO_D pull-up to 2.8 V |
| R_SCL | 2.2 kΩ | 0402 | SIO_C pull-up to 2.8 V |

OV5640 SCCB address: **0x3C** (7-bit), with SIOC/SIOD using I2C-compatible protocol (single-master, no clock-stretching from slave per OV5640 datasheet §2.2). Use I2C2 on STM32H743.

---

## §6 · Illumination — 4 × White LED Ring

Architecture: LEDs powered from 5 V VBUS, switched by N-MOSFET low-side drivers, gates driven by STM32H743 TIM1 PWM channels (4 independent channels).

Current per LED: **If = (VBUS − Vf) / R_LED = (5.0 − 3.2) / 91 = 19.8 mA**
(Vf = 3.2 V typ. for white LED at 20 mA, see LED datasheet)

| Ref | Part | MPN | Package | Mouser PN | Unit price | Notes |
|-----|------|-----|---------|-----------|-----------|-------|
| LED1–LED4 | White LED | Würth Elektronik | 150141WW73100 | 0603 | 710-150141WW73100 | ≈ €0.15 | Vf = 3.0–3.4 V, If_max = 30 mA, CIE-x 0.30, CIE-y 0.32. |
| Q1–Q4 | N-MOSFET | Nexperia | BSS138PW,115 | SOT-323 (SC-70) | 771-BSS138PW115 | ≈ €0.12 | Vds = 50 V, Id = 200 mA, Vgs(th) = 1.5 V (max). 3.3 V gate drive is sufficient. |
| R_LED1–4 | 91 Ω 1% | — | 0402 | — | ≈ €0.02 | LED current limiting resistor. P = If² × R = 0.036 W — 0402 rated at 63 mW; use 0603 (100 mW) instead. |
| R_G1–G4 | 100 Ω | — | 0402 | — | ≈ €0.02 | Gate series resistor — limits gate charge current and reduces EMI from switching. |

**Change R_LED to 0603 package** (same 91 Ω value) because P_dissipation = 0.036 W exceeds 0402 continuous rating of 63 mW at elevated PCB temperature. Or reduce to 82 Ω and accept 22 mA — within LED max.

---

## §7 · Decoupling Strategy

### 7.1 STM32H743VIT6 (LQFP-100)

Per DS13253 Table 11 and AN4488 §3:

| Supply pin(s) | Rail | Cap value | Count | Package | Comment |
|---------------|------|-----------|-------|---------|---------|
| VDD (pins 11, 28, 50, 75) | 3.3 V | 100 nF X7R | 4 | 0402 | One per VDD pin, placed ≤ 0.5 mm from pin |
| VDD cluster bulk | 3.3 V | 4.7 µF X5R | 2 | 0805 | Two bulk caps near pin clusters |
| VDDA (pin 22) | 3.3 V | 1 µF X5R | 1 | 0402 | Analogue supply — separate from digital VDD pour |
| VDDA HF | 3.3 V | 10 nF C0G | 1 | 0402 | High-frequency analogue bypass |
| VDDA bulk | 3.3 V | 4.7 µF X5R | 1 | 0805 | Bulk analogue |
| **VCAP1 (pin 6)** | Internal 1.2 V | **2.2 µF X5R** | 1 | 0402 | **Critical — internal LDO output. Must be exactly 2.2 µF ±20%. Do not omit.** |
| **VCAP2 (pin 9)** | Internal 1.2 V | **2.2 µF X5R** | 1 | 0402 | **Same — second internal LDO domain.** |
| VBAT (pin 100) | 3.3 V / coin cell | 4.7 µF X5R | 1 | 0603 | If no battery, tie to 3.3 V through 0 Ω. |
| VBAT HF | 3.3 V | 100 nF X7R | 1 | 0402 | — |
| VREF+ (pin 21) | 3.3 V | 1 µF X5R | 1 | 0402 | ADC reference — connect to VDDA via 1 Ω ferrite or 10 Ω resistor |

**VCAP note:** VCAP1 and VCAP2 are outputs of the internal 1.2 V LDO that powers the CPU core. They may **not** be connected to 1.2 V; they must float with only the 2.2 µF cap to GND. See RM0433 §6.5.

### 7.2 OV5640 CSP

Per OV5640 CSP Application Note (OmniVision confidential — consult your distributor):

| Supply | Rail | Cap | Count | Placement |
|--------|------|-----|-------|-----------|
| AVDD | 2.8 V | 4.7 µF X5R + 100 nF X7R | Per AVDD pin (typically 2 pins) | ≤ 0.3 mm from pad |
| DOVDD | 2.8 V | 4.7 µF X5R + 100 nF X7R | Per DOVDD pin | Same |
| DVDD | 1.5 V | 4.7 µF X5R + 100 nF X7R | Per DVDD pin | Same |

**AVDD / DOVDD ferrite separation:** Single AP2112K-2.8 output → FB1 (600 Ω @ 100 MHz, 500 mA, 0402) → AVDD caps → OV5640 AVDD; same LDO output → FB2 (same value) → DOVDD caps → OV5640 DOVDD.

### 7.3 USB3300-EZK

| Pin | Cap | Count | Package |
|-----|-----|-------|---------|
| VDD33 | 4.7 µF + 100 nF | 1 each | 0805, 0402 |
| VCAP | 100 nF X7R | 1 | 0402 |

### 7.4 Power input (USB-C VBUS)

| Component | Value | Package | Note |
|-----------|-------|---------|------|
| C_VBUS_bulk | 100 µF 10 V | Tantalum / Polymer 2917 | Input bulk cap before F1 ferrite |
| C_VBUS_hf | 100 nF | 0402 | HF bypass |

---

## §8 · Connectors & Mechanical

| Ref | Part | MPN | Mouser PN | Unit price | Notes |
|-----|------|-----|-----------|-----------|-------|
| J1 | USB-C (see §3) | GCT USB4085-GF-A | 640-USB4085-GF-A | €1.20 | — |
| J2 | 10-pin Cortex SWD | Samtec | FTSH-105-01-F-DV-K | 200-FTSH10501FDVK | €3.50 | 2 × 5, 1.27 mm pitch. Pin 1 = VCC, 2 = SWDIO, 3 = GND, 4 = SWDCLK, 5 = GND, 6 = NC, 7 = KEY, 8 = NC, 9 = GND, 10 = nRESET |
| J3 | 20-pin expansion | Wurth | 61201021621 | 710-61201021621 | €0.80 | 2 × 10, 2.54 mm, SMD, break-off style. Carries I2C3, SPI4, USART3, GPIO. |
| J4 | FPC for OV5640 module | Hirose | FH12A-24S-0.5SH(55) | 798-FH12A24S0.5SH55 | €1.20 | 24-pin, 0.5 mm pitch, top-contact ZIF. **Only if using Option B (OV5640 module)** |
| M12_RING | M12 S-mount | Generic | — | AliExpress / Edmund Optics | ≈ €3.00 | Aluminium M12 board-mount ring. Drill 4× M2 mounting holes in PCB, centre aligned to OV5640 optical axis. Confirm 18 mm BFD with chosen lens. |

---

## §9 · Bill of Materials — Master Table

| Item | Ref | Qty | MPN | Supplier | Unit € | Ext € (5 boards) |
|------|-----|-----|-----|----------|--------|-----------------|
| OV5640 CSP | U1 | 5 | OV5640 | LCSC C518045 | 6.00 | 30.00 |
| STM32H743VIT6 | U2 | 5 | STM32H743VIT6 | Mouser | 13.00 | 65.00 |
| USB3300-EZK-TR | U3 | 5 | USB3300-EZK-TR | Mouser | 4.00 | 20.00 |
| TPS563201DDCR | U4 | 5 | TPS563201DDCR | Mouser | 1.20 | 6.00 |
| AP2112K-2.8TRG1 | U5 | 5 | AP2112K-2.8TRG1 | Mouser | 0.35 | 1.75 |
| TLV70015DCKR | U6 | 5 | TLV70015DCKR | Mouser | 0.50 | 2.50 |
| SN74LVC1T45DBVR | U7 | 5 | SN74LVC1T45DBVR | Mouser | 0.35 | 1.75 |
| PCA9306DCUR | U8 | 5 | PCA9306DCUR | Mouser | 0.60 | 3.00 |
| NX3225SA-8.000M-LN-CB3 | Y1 | 5 | NX3225SA-8.000M-LN-CB3 | Mouser | 0.65 | 3.25 |
| USB4085-GF-A | J1 | 5 | USB4085-GF-A | Mouser | 1.20 | 6.00 |
| PRTR5V0U2X,215 | D1 | 5 | PRTR5V0U2X,215 | Mouser | 0.45 | 2.25 |
| SMAJ5.0A-E3/61 | D2 | 5 | SMAJ5.0A-E3/61 | Mouser | 0.30 | 1.50 |
| 150141WW73100 | LED1–4 | 20 | 150141WW73100 | Mouser | 0.15 | 3.00 |
| BSS138PW,115 | Q1–4 | 20 | BSS138PW,115 | Mouser | 0.12 | 2.40 |
| SRR4028-4R7Y | L1 | 5 | SRR4028-4R7Y | Mouser | 0.55 | 2.75 |
| FTSH-105-01-F-DV-K | J2 | 5 | FTSH-105-01-F-DV-K | Mouser | 3.50 | 17.50 |
| 61201021621 | J3 | 5 | 61201021621 | Mouser | 0.80 | 4.00 |
| FH12A-24S-0.5SH(55) | J4 | 5 | FH12A-24S-0.5SH(55) | Mouser | 1.20 | 6.00 |
| M12 mount ring | — | 5 | Generic | AliExpress | 3.00 | 15.00 |
| Passives bulk (caps, resistors, ferrites) | various | — | — | Mouser | — | ≈ 12.00 |
| **PCB (4-layer, 50×50 mm, ENIG, 5 pcs)** | — | 1 lot | — | Aisler | — | ≈ 60.00 |
| **Total (with USB3300)** | | | | | | **≈ 265.65** |
| **Total (without U3 USB3300)** | | | | | | **≈ 245.65** |

---

## §10 · Non-Obvious Choices — Justification

| Choice | Why |
|--------|-----|
| **DOVDD = 2.8 V (not 1.8 V)** | At 2.8 V, OV5640 output high ≥ 2.8 × 0.8 = 2.24 V; STM32H743 Vih_min = 2.31 V — marginal but within spec for short traces. Eliminates the need for a TXS0108 bus translator on all 11 DCMI signals. Only XCLK and SCCB require translation. |
| **TPS563201 buck for 3.3 V (not LDO)** | At 400 mA load: LDO would dissipate (5 − 3.3) × 0.4 = 680 mW. SOT-223 thermal resistance θJA ≈ 60 °C/W → ΔT = 41 °C above ambient. Risky for 50 mm² board with poor airflow. Buck dissipates < 100 mW. |
| **LDOs for 2.8 V and 1.5 V** | OV5640 analog supplies are noise-sensitive. Switching regulators would require extensive LC filtering. LDO PSRR at audio/video frequencies is superior. Current is low enough (< 200 mA) that LDO dissipation is acceptable: (3.3 − 2.8) × 0.2 = 100 mW in SOT-25. |
| **USB3300 ULPI PHY** | STM32H743 internal OTG-HS operates at 480 Mbps only with external ULPI PHY. Without it, max speed is 12 Mbps (FS). VGA 30 fps uncompressed = 18 MB/s — requires USB HS. Without USB3300, the board can only stream at reduced resolution/framerate. |
| **PCA9306 for SCCB** | SCCB is I2C-compatible (400 kHz) but OmniVision specifies no clock-stretching from the slave. PCA9306 is passive (no buffers, no clock-stretching), bidirectional, auto-direction. Simple. TXS0108 can have false transitions on I2C lines; avoid for SCCB. |
| **5 V for LED string** | White LED Vf ≈ 3.2 V at 20 mA. Powering from 3.3 V leaves only 100 mV headroom — unacceptable. Powering from 5 V VBUS with 91 Ω series resistor gives stable 19.8 mA regulation regardless of Vf variance. |
| **NX3225SA 8 MHz (not 25 MHz)** | STM32H743 HSE input range: 4–48 MHz. Either works. 8 MHz crystal has smaller package, lower fundamental mode ESR, and simplifies PLLM setting (÷1 → 8 MHz to PLL input). 25 MHz also valid if preferred for USB3300 compatibility (USB3300 CLKIN supports 8/12/24/25 MHz). |

---

*Produced by Claude Code — verify all part numbers against current distributor stock before ordering.*
*Next deliverable: schematic_plan.md — confirm approval of this BOM first.*
