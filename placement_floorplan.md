# placement_floorplan.md — Component Placement & Floorplan
## Smart Camera Carrier Board · 50 × 50 mm

---

## ASCII Floorplan (Top Layer, viewed from above)

```
 ┌─────────────────────────────────────────────────────┐
 │  50 mm                                               │
 │ ◄─────────────────────────────────────────────────► │
 │                                                      │ ▲
 │  ┌─────────────┐              ┌──────────────────┐  │ │
 │  │   J2 SWD    │              │  J3 Expansion     │  │ │
 │  │  10-pin     │              │  20-pin 2×10      │  │ │
 │  │  1.27mm     │              │  2.54mm           │  │ │
 │  └─────────────┘              └──────────────────┘  │ │
 │        ▲ Edge of board (top)                         │ │
 │  ┌─────┴─────────────────────────────────────────┐  │ │
 │  │             Y1 8MHz XTAL  U4 Buck             │  │ │
 │  │             ┌──┐          ┌──────┐            │  │ │
 │  │  POWER      │  │   U5     │      │  POWER     │  │ │
 │  │  ZONE       └──┘  2V8LDO │TPS563│  ZONE      │  │ │
 │  │  (L)        U6    ┌───┐  └──────┘  (R)       │  │ │
 │  │             1V5   │   │   L1_4.7µH            │  │ 5
 │  │             LDO   └───┘                       │  │ 0
 │  │  ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─  │  │ │
 │  │                                                │  │ m
 │  │  LED1○      ┌──────────────────────┐   LED2○  │  │ m
 │  │   Q1□       │                      │    Q2□   │  │ │
 │  │             │   STM32H743VIT6      │          │  │ │
 │  │  MCU        │        U2            │   MCU    │  │ │
 │  │  ZONE       │    LQFP-100          │   ZONE   │  │ │
 │  │  (L)        │    14×14 mm          │   (R)    │  │ │
 │  │   Q3□       │                      │    Q4□   │  │ │
 │  │  LED3○      └──────────────────────┘   LED4○  │  │ │
 │  │                                                │  │ │
 │  │  ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─  │  │ │
 │  │                                                │  │ │
 │  │  U7  U8     ┌─────────────────┐    D1  D2     │  │ │
 │  │  (XCLK/I2C) │                 │   (ESD/TVS)   │  │ │
 │  │  level      │  ┌──────────┐   │               │  │ │
 │  │  shift      │  │          │   │   U3 USB3300  │  │ │
 │  │             │  │  OV5640  │   │   QFN-32      │  │ │
 │  │             │  │  U1 CSP  │   │   ┌────────┐  │  │ │
 │  │    SENSOR   │  │  4.2×4.2 │   │   │        │  │  │ ▼
 │  │    ZONE     │  └──────────┘   │   └────────┘  │  │
 │  │             │  M12 RING zone  │               │  │
 │  │             │  Ø9mm cutout    │   J1  USB-C   │  │
 │  │             └─────────────────┘   ┌──────────┐│  │
 │  │                              J4 ──┤  J1      ││  │
 │  │                              FPC  │ (bottom  ││  │
 │  │                              opt  │  edge)   ││  │
 │  └────────────────────────────────── └──────────┘┘  │
 └─────────────────────────────────────────────────────┘
   ← 50 mm →

Legend:
  ○  LED (0603 white)          □  MOSFET Q (BSS138 SOT-323)
  ─ ─  Zone boundary (reference only, not physical)
  Ø9mm  Board cutout for M12 lens tube
```

---

## Zone Definitions

| Zone | Location | Contents | Notes |
|------|----------|----------|-------|
| POWER | Top-left quadrant | U4 (buck), U5 (2.8V LDO), U6 (1.5V LDO), Y1 (crystal) | Keep switching node (SW pin of U4) away from U2/U1. Inductor L1 parallel to board edge. |
| MCU | Centre | U2 STM32H743VIT6 | Centre of board for shortest average trace to all peripherals. VCAP1/VCAP2 caps must be within 1 mm of pins. |
| SENSOR | Bottom-centre | U1 OV5640, M12 ring cutout, J4 (FPC opt.) | Optical axis of U1 must align with M12 ring centre. No vias within 4 mm of U1. |
| USB | Bottom-right | U3 USB3300, J1 USB-C, D1 ESD, D2 TVS | J1 on board edge. U3 as close to J1 as possible. USB diff pair < 30 mm total. |
| LEVEL SHIFT | Bottom-left | U7 SN74LVC1T45, U8 PCA9306 | Between U2 and U1. Minimises XCLK and SCCB trace length. |
| LED RING | 4 corners around M12 ring | LED1–4, Q1–4, R_LED1–4, R_G1–4 | Physically symmetric around optical axis for uniform illumination. |
| DEBUG/IO | Top edge | J2 SWD, J3 Expansion | Top edge for easy probe access. SWD pins face outward. |

---

## Placement Justification — Component by Component

### U2 STM32H743VIT6 (Centre)
The MCU is the routing hub: it connects to every other block. Placing it at the centre
minimises the worst-case trace to the sensor (bottom), USB PHY (right), and IO headers
(top). The LQFP-100 body (14 × 14 mm) occupies 28% of the board area — it must go in
the centre to leave room for decoupling caps on all four sides.

**Decoupling placement:** Place each 100 nF cap within 0.5 mm of its VDD pin.
The MCU has VDD pins on all 4 sides — place caps before routing any other traces.
VCAP1 (pin 6, near pin 1 corner) and VCAP2 (pin 9) — their 2.2 µF caps must be
placed first, within 1 mm of each pin, on the same layer.

### U1 OV5640 (Bottom-centre)
Must be on the optical axis of the M12 lens mount. The M12 ring has a 9 mm through-hole;
U1 must be precisely centred under it. The sensor image area is ~3.67 × 2.74 mm
(5 MP @ 1.4 µm pitch) — ensure the PCB cutout fully clears the active pixel area.

Place U1 first (it has a fixed mechanical constraint) before placing anything else
in the bottom half. Route DCMI traces from U1 northward toward U2.

### U4 TPS563201 (Top-left)
Switching regulator. Place such that:
- SW node (pin 3 → L1 → Cout) forms a tight loop ≤ 5 mm perimeter.
- Cin (input cap) is closest to VIN pin.
- Feedback resistors R_top/R_bot are within 3 mm of FB pin (pin 5).
- The switching current loop (VIN → L → Cout → GND) is on L1; return on L2 GND plane.
Keep the SW node away from U2, U1, and any analogue signals.

### U3 USB3300 QFN-32 (Bottom-right)
Must be as close to J1 USB-C as possible to keep D+/D− traces short (< 20 mm).
Place the 9 thermal vias in the exposed pad before placing any other via in the area.
ULPI bus traces from U3 to U2 run on L1, length-matched, parallel bundle.

### J1 USB-C (Bottom-right edge)
Flush with the bottom board edge (or 0.3 mm setback for courtyard). The USB-C
shell shield tabs are soldered to the GND pour — add thermal relief to allow soldering.

### J2 SWD (Top-left edge) and J3 Expansion (Top-right edge)
Both on the top edge for bench-top access. J2 faces outward (pin 1 toward
the left edge) to accept standard 10-pin ribbon cables. J3 faces outward similarly.
Place DBG_TX/DBG_RX lines (USART3) on J3 pins 1–4.

### LED Ring (Q1–Q4 and LED1–LED4)
LEDs are 0603 SMD; place them at compass points around the M12 ring at a radius of
8–9 mm from the sensor optical axis. MOSFETs (SOT-323) place between each LED and
the nearest MCU TIM1 output pin. Keep LED anode resistors (0603) close to LED anodes.

---

## Layer Usage Summary

| Block | Preferred Layer | Notes |
|-------|----------------|-------|
| MCU signals | L1 | Short runs to decoupling caps |
| DCMI bus | L1 | North from U1 to U2 |
| USB diff pair | L1 | Controlled impedance, no layer changes |
| ULPI bus | L1 | Length-matched; avoid L4 (extra via delay) |
| Power traces VCC_3V3 | L3 polygon | Power plane island |
| Power traces VCC_2V8 | L3 polygon | Separate island |
| Power traces VCC_1V5 | L3 polygon | Separate island |
| GND | L2 (solid pour) | Unbroken beneath entire board |
| LED PWM, UART, SWD | L1 or L4 | Low priority, route last |
| SCCB, XCLK | L1 | Short — U1 to U7/U8 to U2 |
