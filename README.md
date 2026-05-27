# Smart Camera Carrier Board

**OV5640 5 MP · STM32H743VIT6 · USB 2.0 High Speed · M12 Lens · 50 × 50 mm · 4-layer**

Embedded vision carrier board designed for intelligent inspection and machine-vision
applications. The board captures full-resolution 5 MP frames from an OmniVision OV5640
image sensor over the STM32H743's DCMI bus, processes them on-chip, and streams over
USB High Speed (480 Mbps via ULPI PHY) to a host PC or embedded Linux SBC.

---

## Block Diagram

```mermaid
flowchart TD
    USBC["USB-C Connector\n(J1 GCT USB4085)"]
    ESD["ESD Protect\n(D1 PRTR5V0U2X)"]
    PHY["USB HS PHY\n(U3 USB3300 ULPI)"]
    MCU["STM32H743VIT6\n480 MHz Cortex-M7\n(U2 LQFP-100)"]
    SENSOR["OV5640 5MP\nImage Sensor\n(U1 CSP)"]
    XCLK_TR["XCLK Level Shift\n3.3V→2.8V\n(U7 SN74LVC1T45)"]
    I2C_TR["SCCB Level Shift\n3.3V↔2.8V\n(U8 PCA9306)"]
    BUCK["3.3V 3A Buck\n(U4 TPS563201)"]
    LDO28["2.8V 600mA LDO\n(U5 AP2112K-2.8)\nAVDD + DOVDD"]
    LDO15["1.5V 200mA LDO\n(U6 TLV70015)\nDVDD"]
    LED["4× White LED Ring\n(LED1-4 + Q1-4 BSS138)"]
    SWD["10-pin SWD Header\n(J2 Samtec FTSH-105)"]
    EXP["20-pin Expansion\n(J3 I2C/SPI/UART/GPIO)"]
    XTAL["8 MHz Crystal\n(Y1 NX3225SA)"]

    USBC -->|"VBUS 5V"| BUCK
    USBC -->|"VBUS 5V"| LED
    USBC <-->|"D+/D- HS"| ESD
    ESD <-->|"D+/D-"| PHY
    PHY <-->|"ULPI 8-bit"| MCU
    BUCK -->|"3.3V"| MCU
    BUCK -->|"3.3V"| PHY
    BUCK -->|"3.3V"| LDO28
    BUCK -->|"3.3V"| LDO15
    BUCK -->|"3.3V"| XCLK_TR
    BUCK -->|"3.3V"| I2C_TR
    LDO28 -->|"2.8V AVDD\n2.8V DOVDD"| SENSOR
    LDO15 -->|"1.5V DVDD"| SENSOR
    MCU -->|"MCO1 24MHz 3.3V"| XCLK_TR
    XCLK_TR -->|"XCLK 24MHz 2.8V"| SENSOR
    MCU <-->|"I2C4 3.3V"| I2C_TR
    I2C_TR <-->|"SCCB 2.8V"| SENSOR
    SENSOR -->|"DCMI 8-bit\nPIXCLK HSYNC VSYNC"| MCU
    MCU -->|"TIM1 CH1-4 PWM"| LED
    MCU <-->|"SWD/JTAG"| SWD
    MCU <-->|"USART3/I2C3/SPI4"| EXP
    XTAL -->|"HSE 8MHz"| MCU
```

---

## Hardware Specification

| Parameter | Value |
|-----------|-------|
| Image sensor | OmniVision OV5640, 5 MP, 2592 × 1944 |
| Interface | 8-bit parallel DVP (DCMI), I2C SCCB config |
| Host MCU | STM32H743VIT6, Cortex-M7, 480 MHz, LQFP-100 |
| Lens mount | M12 / S-mount, 18 mm back-focal distance |
| USB | USB 2.0 High Speed (480 Mbps) via ULPI PHY (USB3300) |
| Debug | UART3 TX/RX, 10-pin Cortex SWD header |
| Expansion | 20-pin 2.54 mm header (I2C, SPI, UART, GPIO) |
| Illumination | 4× white LED ring, individual PWM (TIM1 CH1–CH4) |
| Power input | USB-C 5 V |
| Rails | 3.3 V / 2.8 V / 1.5 V |
| Board size | 50 × 50 mm |
| Layers | 4-layer, 1.6 mm, ENIG |
| Impedance | 50 Ω SE, 90 Ω differential (USB) |
| Target fab | Aisler or Eurocircuits, IPC-A-600 Class 2 |

### Layer Stack

| Layer | Function | Copper weight | Thickness |
|-------|----------|--------------|-----------|
| L1 | Top signal | 0.5 oz | — |
| — | Prepreg (εr 4.3) | — | 0.21 mm |
| L2 | GND plane (solid) | 1.0 oz | — |
| — | Core | — | 1.18 mm |
| L3 | Power plane (split 3.3V / 2.8V / 1.5V) | 1.0 oz | — |
| — | Prepreg (εr 4.3) | — | 0.21 mm |
| L4 | Bottom signal | 0.5 oz | — |

---

## Repository Structure

```
smart-camera-carrier/
│
├── README.md                     ← This file
├── .gitignore
│
├── component_selection.md        ← Deliverable 1: BOM + decoupling strategy
├── schematic_plan.md             ← Deliverable 2: Sheet hierarchy + nets
├── altium_library.md             ← Deliverable 3: Symbols + footprints to create
├── design_rules.txt              ← Deliverable 4: Altium DRC rule values
├── placement_floorplan.md        ← Deliverable 5: ASCII floorplan + justification
├── routing_plan.md               ← Deliverable 6: Net routing order + layer map
├── bringup_checklist.md          ← Deliverable 7: Bring-up procedure
│
└── scripts/
    └── altium_script.pas         ← Deliverable 8: DelphiScript automation
```

Altium Designer project files (`.PrjPcb`, `.SchDoc`, `.PcbDoc`) are **not** committed —
they are binary and change with every save. Use this repo for documentation,
design rules, and scripts only.

---

## Getting Started

### 1. Build environment
- Altium Designer 23+ (or AD22 with legacy library support)
- arm-none-eabi-gcc 13+ (for firmware)
- STM32CubeIDE or STM32CubeMX for HAL code generation

### 2. Create the Altium project
1. Create new PCB project in Altium Designer
2. Add sheets per `schematic_plan.md` hierarchy
3. Import net classes and rules from `design_rules.txt`
4. Run `scripts/altium_script.pas` to auto-apply rules

### 3. Order the PCB
- Fab: [Aisler](https://aisler.net) (4-layer, ENIG, IPC Class 2)
- Layer stack: confirm impedance with Aisler's stack-up PDF before ordering
- Drill: 0.3 mm minimum, 0.5 mm via pad

### 4. Assembly
- Reflow passives (stencil + hotplate/oven)
- Hand-solder STM32H743VIT6 (LQFP-100, 0.5 mm pitch)
- Hand-solder OV5640 CSP (hot-air required) **or** fit FPC connector for OV5640 module
- See `bringup_checklist.md` for power-on sequence

---

## Status

| Deliverable | Status |
|-------------|--------|
| component_selection.md | ✅ Complete — awaiting BOM confirmation |
| schematic_plan.md | ✅ Draft |
| altium_library.md | ✅ Draft |
| design_rules.txt | ✅ Draft |
| placement_floorplan.md | ✅ Draft |
| routing_plan.md | ✅ Draft |
| bringup_checklist.md | ✅ Draft |
| altium_script.pas | ✅ Skeleton |
| PCB layout | 🔲 Not started |
| Fabrication | 🔲 Not started |
| Bring-up | 🔲 Not started |

---

## License

Hardware design files: **CERN Open Hardware Licence v2 – Permissive (CERN-OHL-P)**
Firmware: **MIT**

---

*Photos placeholder — add assembly and bring-up photos here after fabrication.*
