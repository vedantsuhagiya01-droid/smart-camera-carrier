# routing_plan.md — Routing Order & Layer Assignments
## Smart Camera Carrier Board

Route in the order listed. Finish each group completely before starting the next.
Use Altium's **Interactive Router** with push-and-shove enabled for all controlled-
impedance nets. Use **Interactive Diff Pair Router** for USB_DIFF.

---

## Pass 0 — Preparation (before routing)

1. Confirm all components are placed per `placement_floorplan.md`.
2. Confirm decoupling caps are placed first (before SMD routing pass).
3. Add L2 GND polygon (solid, whole board).
4. Add L3 power plane polygons:
   - VCC_3V3 island: top-left quadrant + MCU area (≈ 70% of L3)
   - VCC_2V8 island: around U1 sensor area
   - VCC_1V5 island: small island near U1 DVDD caps
   - 0.5 mm isolation gap between all L3 islands.
5. Pour all polygons — verify no copper islands, no slivers < 0.3 mm.
6. Enable design rules from `design_rules.txt`.
7. Run DRC — fix all clearance violations before routing signal traces.

---

## Pass 1 — Power Connections

Priority: highest. Route before any signal.

| Net | Layer | Width | Notes |
|-----|-------|-------|-------|
| 5V_VBUS | L1 | 0.80 mm | J1 VBUS → F1 ferrite → C_VBUS_bulk → splits |
| VCC_3V3 (U4 output) | L1 → L3 via | 0.50 mm | Short via from U4 Vout to L3 VCC_3V3 plane |
| U4 SW node | L1 | 0.50 mm | Tight loop: U4.SW → L1 → C_out. Keep loop < 5 mm. **Critical EMI net.** |
| VCC_2V8 (U5 output) | L1 → via | 0.30 mm | U5 Vout → C_2V8 → via → L3 VCC_2V8 island |
| VCC_1V5 (U6 output) | L1 → via | 0.25 mm | U6 Vout → C_1V5 → via → L3 VCC_1V5 island |
| GND all decoupling | L1 → L2 via | multiple | Via per cap as close to pad as possible |
| VCAP1, VCAP2 | L1 | 0.20 mm | U2 pin → 2.2 µF → GND via. **Do not share via with other caps.** |
| AGND (sensor) | L1 → L2 via | 0.30 mm | U1 AGND pads → dedicated GND via directly under U1 |

---

## Pass 2 — USB Differential Pair (USB_DP / USB_DM)

**Most critical signal routing.** Do this second, before the board fills in.

| Net | Layer | Width | Gap (S) | Impedance | Max length |
|-----|-------|-------|---------|-----------|-----------|
| USB_DP | L1 | 0.15 mm | 0.15 mm | 90 Ω diff | 30 mm total |
| USB_DM | L1 | 0.15 mm | 0.15 mm | 90 Ω diff | = USB_DP ±0.25 mm |

**Rules:**
- Route from J1 D+/D− → D1 ESD (PRTR5V0U2X) → U3 USB3300 DP/DM.
- No layer changes (vias prohibited on diff pair between J1 and U3).
- No 90° bends — use 45° or curved routing only.
- No stubs. No test points on this net.
- Matched length to ±0.25 mm. Use accordion (meander) on the shorter trace if needed.
- Maintain 0.25 mm clearance from any other trace.
- Confirm W = 0.15 mm, S = 0.15 mm against Aisler's impedance table before fab.
- Add ERC rule exception: "USB D+/D− are output-to-output" (PHY drives both).

---

## Pass 3 — ULPI Bus (U3 → U2)

12 signals: DATA[7:0], CLK, DIR, NXT, STP.

| Net group | Layer | Width | Impedance | Notes |
|-----------|-------|-------|-----------|-------|
| ULPI_D[0:7] | L1 | 0.15 mm | 50 Ω SE | Route as a parallel bus, north from U3 to U2 |
| ULPI_CLK | L1 | 0.15 mm | 50 Ω SE | U3.CLKOUT → U2.PA5. Length reference for group |
| ULPI_DIR | L1 | 0.15 mm | — | U3 → U2 |
| ULPI_NXT | L1 | 0.15 mm | — | U3 → U2 |
| ULPI_STP | L1 | 0.15 mm | — | U2 → U3 |

**Rules:**
- Keep all ULPI traces on L1.
- Length-match all ULPI_D[0:7] and ULPI_CLK to within ±5 mm.
  ULPI_CLK is the reference length — meander the shorter data traces.
- Route as a tight parallel bundle — 0.15 mm traces with 0.15 mm gaps.
- Avoid crossing the USB_DIFF traces (route ULPI north of the USB area).
- No vias if possible; if forced to dive to L4, add matched via pairs on all ULPI nets.

---

## Pass 4 — DCMI Bus (U1 → U2)

11 signals: D[7:0], PIXCLK, HSYNC, VSYNC.

| Net group | Layer | Width | Notes |
|-----------|-------|-------|-------|
| DCMI_D[0:7] | L1 | 0.15 mm | Route northward from U1 to U2. |
| DCMI_PIXCLK | L1 | 0.15 mm | Route alongside data signals. |
| DCMI_HSYNC | L1 | 0.15 mm | — |
| DCMI_VSYNC | L1 | 0.15 mm | — |

**Rules:**
- Length-match DCMI_D[0:7] and DCMI_PIXCLK to ±5 mm (PIXCLK is reference).
- HSYNC and VSYNC are slow (frame-rate signals); no length constraint.
- Avoid routing under U1 sensor area — go around the M12 ring keepout.
- Preferred route: exit U1 from north edge, route to U2 south face.
- All on L1. Short vias to MCU pads only if pin is on bottom face
  (LQFP-100 has all pins on L1-accessible surface).

---

## Pass 5 — XCLK and Level Translators

| Net | Layer | Width | Route |
|-----|-------|-------|-------|
| XCLK_3V | L1 | 0.15 mm | U2.PA8 (MCO1) → U7.A (SN74LVC1T45) |
| XCLK_2V8 | L1 | 0.15 mm | U7.B → U1.XCLK |
| SCCB_SCL (3.3V side) | L1 | 0.15 mm | U2.PD12 → U8.SCL1 |
| SCCB_SDA (3.3V side) | L1 | 0.15 mm | U2.PD13 → U8.SDA1 |
| CAM_SCCB_SCL (2.8V) | L1 | 0.15 mm | U8.SCL2 → R_SCL → U1.SIO_C |
| CAM_SCCB_SDA (2.8V) | L1 | 0.15 mm | U8.SDA2 → R_SDA → U1.SIO_D |
| CAM_PWDN | L1 | 0.15 mm | U2.PD0 → R_PWDN → U1.PWDN |
| CAM_RESET | L1 | 0.15 mm | U2.PD1 → R_RESET → U1.RESETB |

**Rules:**
- XCLK_3V and XCLK_2V8 should be ≤ 15 mm total. 24 MHz — not critical for impedance,
  but avoid running parallel to DCMI data for > 10 mm (crosstalk).
- SCCB lines: 400 kHz I2C — no length constraint. Route cleanly, no stubs.

---

## Pass 6 — SWD Debug

| Net | Layer | Width | Route |
|-----|-------|-------|-------|
| SWD_IO | L1 | 0.15 mm | U2.PA13 → J2 pin 2 |
| SWD_CLK | L1 | 0.15 mm | U2.PA14 → J2 pin 4 |
| SWD_SWO | L1 | 0.15 mm | U2.PB3 → J2 pin 6 |
| SWD_NRST | L1 | 0.15 mm | U2.NRST → J2 pin 10 |
| VCC_3V3 → J2 | L1 | 0.30 mm | Pin 1 of J2 = VCC reference |

No constraints. Route after all high-priority nets are complete.

---

## Pass 7 — LED PWM and LED Current Paths

| Net | Layer | Width | Route |
|-----|-------|-------|-------|
| LED1_PWM–LED4_PWM | L1 | 0.15 mm | U2 TIM1 CH1–CH4 → 100Ω resistor → Q1–Q4 gate |
| MOSFET drain to LED cathode | L1 | 0.20 mm | Q1.drain → LED1.K (0603) |
| 5V_FILT to LED anode resistors | L1 | 0.50 mm | 5V_FILT → R_LED1–4 top |

LEDs are at the board periphery — route last without constraint.

---

## Pass 8 — UART Debug and Expansion Header

| Net | Layer | Width | Route |
|-----|-------|-------|-------|
| DBG_TX | L1 or L4 | 0.15 mm | U2.PD8 → J3 pin (assign in schematic) |
| DBG_RX | L1 or L4 | 0.15 mm | U2.PD9 → J3 pin |
| EXP_SDA, EXP_SCK, etc. | L1 or L4 | 0.15 mm | U2 → J3 |

Route on L4 if L1 is congested in the MCU-to-top-edge region.

---

## Pass 9 — Copper Pour and Cleanup

1. Re-pour all polygons (GND on L2, power islands on L3).
2. Add GND pour on L1 (outside all signal traces) — 0.15 mm clearance.
3. Add GND pour on L4 — 0.15 mm clearance.
4. Verify thermal relief on all through-hole pads and hand-solder SMD pads.
5. Run full DRC — zero errors expected.
6. Inspect 3D view for component height conflicts above M12 ring.
7. Check J1 USB-C mechanical fit with board edge.

---

## Special Handling Notes

### U4 Buck Converter SW Node
The switched node (U4 pin 3) is the most EMI-sensitive point on the board.
- Route SW node as short as possible (< 5 mm, enclosed loop with Cin and Cout).
- Do NOT run any signal trace alongside the SW node trace.
- The L2 GND plane must be continuous below the SW node — no splits, no vias nearby.

### OV5640 Optical Keepout
No copper, no via, no silkscreen within the 9 mm M12 lens hole.
The sensor active area (≈ 3.67 × 2.74 mm) must have an unobstructed path to the lens.
Check this in 3D view with the M12 lens STEP model installed.

### USB-C Shield Tabs
J1 has 4 mechanical shield tabs. Connect all 4 to GND via 4.7 Ω / 100 pF RC filter
(chassis ground filtering). Place RC filter components within 2 mm of each tab.

### Crystal Y1 Placement
Y1 must be < 5 mm from U2 OSC_IN / OSC_OUT pins (PH0/PH1 on LQFP-100).
Keep Y1, C_X1, C_X2 away from the SW node and LED PWM traces.
GND return for crystal: both cap negative terminals share one GND via,
placed directly between the two caps.
