# schematic_plan.md — Schematic Hierarchy & Net Conventions
## Smart Camera Carrier Board

---

## Sheet Hierarchy

```
SCH_TOP.SchDoc  (top-level, contains only sheet symbols + title block)
├── SCH_POWER.SchDoc        Sheet 1 — Power rails, LDOs, buck, input filter
├── SCH_MCU.SchDoc          Sheet 2 — STM32H743VIT6, crystal, decoupling
├── SCH_SENSOR.SchDoc       Sheet 3 — OV5640, level translators, XCLK
├── SCH_USB.SchDoc          Sheet 4 — USB3300 PHY, USB-C connector, ESD
└── SCH_IO.SchDoc           Sheet 5 — SWD header, expansion header, LEDs, UART
```

Each sub-sheet has a single sheet-entry port pair per cross-sheet net
(use Altium **"Port"** and **"Sheet Entry"** objects, not net labels across sheets).
Global power nets (VCC_3V3, VCC_2V8, VCC_1V5, GND) are **global labels** — they
propagate across all sheets without sheet entries.

---

## Net Naming Convention

| Pattern | Example | Meaning |
|---------|---------|---------|
| `VCC_<voltage>` | `VCC_3V3`, `VCC_2V8`, `VCC_1V5` | Power rail (global) |
| `GND` | `GND` | Digital ground (global) |
| `AGND` | `AGND` | Analogue ground (sensor area, starred at U6 output cap) |
| `<PERIPH>_<SIGNAL>` | `DCMI_D0`, `USB_DP`, `SWD_CLK` | Peripheral bus signal |
| `MCU_<PORT><PIN>` | `MCU_PA6` | MCU GPIO net before function assignment |
| `CAM_<SIGNAL>` | `CAM_XCLK`, `CAM_PWDN`, `CAM_RESET` | Camera control signals |
| `LED<N>_PWM` | `LED1_PWM`, `LED2_PWM` | LED PWM drive nets |
| `ULPI_<SIGNAL>` | `ULPI_D0`, `ULPI_CLK`, `ULPI_DIR` | USB ULPI bus |
| `EXP_<NAME>` | `EXP_SDA`, `EXP_SCK` | Expansion header signals |
| `XCLK_3V` | — | MCO1 output before level translator (3.3 V side) |
| `XCLK_2V8` | — | MCO1 output after level translator (2.8 V side) |

**Rules:**
- All caps, underscores only, no spaces.
- Net names match net class names where applicable.
- Do not use Altium auto-generated names (Net00001 etc.) — always assign explicit labels.

---

## Net Classes (define in Altium → Design → Classes)

| Class name | Members (nets) | Routing intent |
|------------|---------------|----------------|
| `POWER` | VCC_3V3, VCC_2V8, VCC_1V5, GND, AGND | Wide traces, polygon fills |
| `DCMI` | DCMI_D0–D7, DCMI_PIXCLK, DCMI_HSYNC, DCMI_VSYNC | Length-matched group |
| `ULPI` | ULPI_D0–D7, ULPI_CLK, ULPI_DIR, ULPI_NXT, ULPI_STP | Controlled-impedance, length-matched |
| `USB_DIFF` | USB_DP, USB_DM | 90 Ω differential pair |
| `SCCB` | SCCB_SCL, SCCB_SDA | I2C, 2.2 kΩ pull-ups to VCC_2V8 |
| `LED_PWM` | LED1_PWM–LED4_PWM | Short, thin traces to MOSFET gates |
| `SWD` | SWD_CLK, SWD_IO, SWD_SWO, SWD_NRST | Medium priority |
| `XCLK` | XCLK_3V, XCLK_2V8 | Short, 50 Ω controlled |

---

## Pin Assignments — STM32H743VIT6 LQFP-100

> ⚠ Cross-reference every pin number against **DS13253 Table 9** (Pin definitions for
> LQFP100) before placing in Altium. Numbers below are signal names confirmed from the
> alternate function table; physical pin numbers vary.

### DCMI (Sheet 3)

| Net | MCU Signal | AF | Pin name | Note |
|-----|------------|-----|---------|------|
| DCMI_PIXCLK | DCMI_PIXCLK | AF13 | PA6 | Route short, directly to MCU |
| DCMI_HSYNC | DCMI_HSYNC | AF13 | PA4 | — |
| DCMI_VSYNC | DCMI_VSYNC | AF13 | PB7 | — |
| DCMI_D0 | DCMI_D0 | AF13 | PC6 | — |
| DCMI_D1 | DCMI_D1 | AF13 | PC7 | — |
| DCMI_D2 | DCMI_D2 | AF13 | PC8 | — |
| DCMI_D3 | DCMI_D3 | AF13 | PC9 | — |
| DCMI_D4 | DCMI_D4 | AF13 | PC11 | Verify on LQFP-100 |
| DCMI_D5 | DCMI_D5 | AF13 | PB6 | — |
| DCMI_D6 | DCMI_D6 | AF13 | PB8 | — |
| DCMI_D7 | DCMI_D7 | AF13 | PB9 | — |

### SCCB / I2C4 (Sheet 3)

| Net | MCU Signal | AF | Pin name | Note |
|-----|------------|-----|---------|------|
| SCCB_SCL | I2C4_SCL | AF4 | PD12 | Pull-up 2.2 kΩ to VCC_2V8 (on U8 side 2) |
| SCCB_SDA | I2C4_SDA | AF4 | PD13 | Pull-up 2.2 kΩ to VCC_2V8 (on U8 side 2) |

### XCLK / MCO1 (Sheet 3)

| Net | MCU Signal | Pin name | Target | Note |
|-----|------------|---------|--------|------|
| XCLK_3V | MCO1 | PA8 | U7 pin A | 24 MHz. MCO1 source = PLL2_P ÷ divider. |

### USB ULPI (Sheet 4)

> ⚠ Verify PI11 (ULPI_DIR) and PH4 (ULPI_NXT) availability on LQFP-100.
> If those ports are not bonded out, use PC2 (ULPI_DIR, AF10) and PC3 (ULPI_NXT, AF10).

| Net | MCU Signal | AF | Pin name |
|-----|------------|-----|---------|
| ULPI_CLK | OTG_HS_ULPI_CK | AF10 | PA5 |
| ULPI_D0 | OTG_HS_ULPI_D0 | AF10 | PA3 |
| ULPI_D1 | OTG_HS_ULPI_D1 | AF10 | PB0 |
| ULPI_D2 | OTG_HS_ULPI_D2 | AF10 | PB1 |
| ULPI_D3 | OTG_HS_ULPI_D3 | AF10 | PB10 |
| ULPI_D4 | OTG_HS_ULPI_D4 | AF10 | PB11 |
| ULPI_D5 | OTG_HS_ULPI_D5 | AF10 | PB12 |
| ULPI_D6 | OTG_HS_ULPI_D6 | AF10 | PB13 |
| ULPI_D7 | OTG_HS_ULPI_D7 | AF10 | PB5 |
| ULPI_DIR | OTG_HS_ULPI_DIR | AF10 | PI11 (or PC2) |
| ULPI_NXT | OTG_HS_ULPI_NXT | AF10 | PH4 (or PC3) |
| ULPI_STP | OTG_HS_ULPI_STP | AF10 | PC0 |

### SWD (Sheet 5)

| Net | MCU Signal | AF | Pin name |
|-----|------------|-----|---------|
| SWD_IO | JTMS-SWDIO | AF0 | PA13 |
| SWD_CLK | JTCK-SWCLK | AF0 | PA14 |
| SWD_SWO | JTDO-TRACESWO | AF0 | PB3 |
| SWD_NRST | NRST | — | NRST (pin 14) |

### UART Debug (Sheet 5)

| Net | MCU Signal | AF | Pin name |
|-----|------------|-----|---------|
| DBG_TX | USART3_TX | AF7 | PD8 |
| DBG_RX | USART3_RX | AF7 | PD9 |

### LED PWM / TIM1 (Sheet 5)

| Net | MCU Signal | AF | Pin name | Target |
|-----|------------|-----|---------|--------|
| LED1_PWM | TIM1_CH1 | AF1 | PE9 | Q1 gate |
| LED2_PWM | TIM1_CH2 | AF1 | PE11 | Q2 gate |
| LED3_PWM | TIM1_CH3 | AF1 | PE13 | Q3 gate |
| LED4_PWM | TIM1_CH4 | AF1 | PE14 | Q4 gate |

### Camera Control GPIO (Sheet 3)

| Net | MCU Pin | Direction | Default state |
|-----|---------|-----------|--------------|
| CAM_PWDN | PD0 (GPIO_OUT) | MCU → OV5640 PWDN | Low (camera on) |
| CAM_RESET | PD1 (GPIO_OUT) | MCU → OV5640 RESETB | High (out of reset) |

Schematic pull resistors:
- CAM_PWDN: 10 kΩ pull-down to GND (camera active when MCU tristates)
- CAM_RESET: 10 kΩ pull-up to VCC_2V8 (sensor in normal operation when MCU tristates)

---

## Key Netlists (one connection per line)

### Power (SCH_POWER)

```
VCC_3V3 : U4.VOUT, U2.VDD[×4], U2.VDDA, U2.VREF+, U3.VDD33, U5.VIN, U6.VIN,
           U7.VCCA, U8.VREF1, R_CC1.1, R_CC2.1, R_G[1-4].1
VCC_2V8 : U5.VOUT, U8.VREF2, R_SDA.1, R_SCL.1, CAM_RESET_PU.1
VCC_1V5 : U6.VOUT
GND     : J1.GND[×2], U4.GND, U5.GND, U6.GND, C_VBUS_bulk.2, D2.A, F1.2→split
5V_VBUS : J1.VBUS, D2.K, F1.1, C_VBUS_bulk.1
5V_FILT : F1.2, LED[1-4] anode resistor top
```

### Sensor (SCH_SENSOR)

```
DCMI_D0     : U2.PC6, U1.Y2
DCMI_D1     : U2.PC7, U1.Y3
DCMI_D2     : U2.PC8, U1.Y4
DCMI_D3     : U2.PC9, U1.Y5
DCMI_D4     : U2.PC11, U1.W2
DCMI_D5     : U2.PB6, U1.W3
DCMI_D6     : U2.PB8, U1.W4
DCMI_D7     : U2.PB9, U1.W5
DCMI_PIXCLK : U2.PA6, U1.PCLK
DCMI_HSYNC  : U2.PA4, U1.HREF
DCMI_VSYNC  : U2.PB7, U1.VSYNC
XCLK_3V     : U2.PA8, U7.A
XCLK_2V8    : U7.B, U1.XCLK
SCCB_SCL    : U2.PD12, U8.SDA1  [note: PCA9306 pin 4 = SCL1]
SCCB_SDA    : U2.PD13, U8.SCL1  [note: PCA9306 pin 3 = SDA1]
CAM_SCCB_SCL: U8.SCL2, U1.SIO_C, R_SCL.2
CAM_SCCB_SDA: U8.SDA2, U1.SIO_D, R_SDA.2
CAM_PWDN    : U2.PD0, U1.PWDN, R_PWDN.2
CAM_RESET   : U2.PD1, U1.RESETB, R_RESET.2
VCC_2V8     : U1.AVDD[×N], U1.DOVDD[×N], FB1.1, FB2.1
VCC_1V5     : U1.DVDD[×N]
AGND        : U1.AGND, C_AVDD.2, C_DOVDD.2, C_DVDD.2
```

*(OV5640 CSP pad names — confirm exact names from OmniVision CSP package drawing)*

### USB (SCH_USB)

```
USB_DP      : J1.D+, D1.A1, U3.DP
USB_DM      : J1.D−, D1.A2, U3.DM
ULPI_CLK    : U3.CLKOUT, U2.PA5
ULPI_D0     : U3.DATA0, U2.PA3
ULPI_D1     : U3.DATA1, U2.PB0
ULPI_D2     : U3.DATA2, U2.PB1
ULPI_D3     : U3.DATA3, U2.PB10
ULPI_D4     : U3.DATA4, U2.PB11
ULPI_D5     : U3.DATA5, U2.PB12
ULPI_D6     : U3.DATA6, U2.PB13
ULPI_D7     : U3.DATA7, U2.PB5
ULPI_DIR    : U3.DIR, U2.PI11
ULPI_NXT    : U3.NXT, U2.PH4
ULPI_STP    : U3.STP, U2.PC0
USB3300_RST : R_RESET_USB.2, U3.RESETB
USB_VBUS    : J1.VBUS → resistor divider → U2.PA9 (VBUS sense GPIO)
CC1         : J1.CC1, R_CC1.2
CC2         : J1.CC2, R_CC2.2
```

---

## ERC Expectations

The following ERC errors are **expected and acceptable** — add them to the ERC
exclusion list in Altium before running a check:

| Error | Ref | Reason |
|-------|-----|--------|
| Pin not connected | U2.VCAP1, U2.VCAP2 | Cap to GND only — no net label needed; connect C directly |
| Output drives output | SWD_IO (PA13) | Bidirectional; direction set at runtime |
| Passive pin unconnected | Y1.GND pin | Crystal case GND — add to schematic GND explicitly |
| Multiple PWR_FLAG sources | VCC_3V3 | Place one PWR_FLAG per supply rail to suppress false warnings |

All OV5640 pins not listed in the netlist above (e.g., test pads, NC pads) must be
explicitly tied to GND or VCC_2V8 per OV5640 datasheet Table 3 note —
do not leave them as true NC in Altium (ERC will warn correctly).
