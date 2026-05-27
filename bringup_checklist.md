# bringup_checklist.md — Board Bring-Up Procedure
## Smart Camera Carrier Board

> Complete each section in order. **Never apply power to the next stage
> until all items in the current stage pass.**
> Use a bench power supply with current limiting (set to 200 mA limit) for
> first power-on — never power from USB until the board passes §2.

---

## Tools Required

- Bench PSU (0–5 V, current limiting, ammeter display)
- Multimeter
- Oscilloscope (≥ 100 MHz bandwidth)
- Current probe (optional but useful)
- USB-UART adapter (3.3 V level, e.g. CP2102)
- ST-Link V2 or Nucleo ST-Link
- Serial terminal: PuTTY or Tera Term at 115200 baud, 8N1
- STM32CubeIDE or OpenOCD

---

## §1 — Visual Inspection (before power-on)

- [ ] All SMD passives are oriented correctly (polarised caps, diodes).
- [ ] STM32H743VIT6 (U2): no bridged pads on 0.5 mm pitch. Check under magnifier.
- [ ] OV5640 (U1): centred on footprint. No shifted CSP pads.
- [ ] USB3300 (U3): exposed pad has solder (check with multimeter continuity to GND).
- [ ] USB-C (J1): shell tabs soldered, no solder bridges on D+/D−/CC pads.
- [ ] Ferrite bead F1: not replaced with 0 Ω (verify with multimeter in resistance mode, expect 0.1–2 Ω DC).
- [ ] Y1 crystal: correct orientation (check case GND pad).
- [ ] No debris or solder balls on the board (use compressed air).

---

## §2 — Power Rail Verification (bench PSU, no MCU firmware)

Connect bench PSU: **+5 V** to J1 VBUS test point (TP4) and **GND** to TP5.
Start at **current limit 50 mA**. Increase to 200 mA after first checks pass.

### 2.1 Cold resistance check (PSU off, measure at test points)

| Measurement | Expected | Pass? |
|-------------|----------|-------|
| TP4 (5V_VBUS) to GND resistance | > 10 Ω (not shorted) | ☐ |
| VCC_3V3 to GND resistance | > 50 Ω (not shorted) | ☐ |
| VCC_2V8 to GND resistance | > 50 Ω | ☐ |
| VCC_1V5 to GND resistance | > 50 Ω | ☐ |

### 2.2 Power-on (5 V applied via PSU)

| Measurement | Expected | Pass? |
|-------------|----------|-------|
| PSU current at 5 V input | 20–80 mA (quiescent) | ☐ |
| TP1 (VCC_3V3) | 3.28–3.32 V | ☐ |
| TP2 (VCC_2V8) | 2.76–2.84 V | ☐ |
| TP3 (VCC_1V5) | 1.47–1.53 V | ☐ |
| TP4 (5V_VBUS) | 4.85–5.15 V | ☐ |

> If any rail is 0 V: check the corresponding regulator output pin with a probe.
> If any rail is wrong voltage: check feedback resistors (U4) or LDO enable pin.
> If PSU trips overcurrent immediately: short circuit — use IR camera or touch test.

### 2.3 Ripple check (oscilloscope, AC coupled, 10 mV/div)

| Rail | Point | Max ripple | Pass? |
|------|-------|-----------|-------|
| VCC_3V3 | TP1 | < 20 mV pk-pk | ☐ |
| VCC_2V8 | TP2 | < 10 mV pk-pk | ☐ |
| VCC_1V5 | TP3 | < 10 mV pk-pk | ☐ |

> If 3.3 V has high ripple: check U4 inductor L1 solder, Cout values.
> If 2.8V or 1.5V has high ripple: verify LDO output caps (4.7µF X5R) are present.

---

## §3 — MCU First-Time Programming (ST-Link)

### 3.1 Connect ST-Link

Connect 10-pin ribbon cable from ST-Link to J2 (FTSH-105):

| J2 Pin | Signal | ST-Link pin |
|--------|--------|-------------|
| 1 | VCC_3V3 | VCC (reference only — do not power from ST-Link) |
| 2 | SWDIO | SWDIO |
| 3 | GND | GND |
| 4 | SWDCLK | SWDCLK |
| 10 | nRESET | nRST |

Board is powered from bench PSU (or USB-C after §2 passes).

### 3.2 OpenOCD connection test

```bash
openocd -f interface/stlink.cfg -f target/stm32h7x.cfg
```

Expected output:
```
Info : STLINK V2 ...
Info : stm32h7x.cpu: hardware has 8 breakpoints ...
```

- [ ] OpenOCD connects without error.
- [ ] Target shows `STM32H743VITx` (or similar H7 variant).

> If connection fails: check SWD_NRST is pulled high (R_RESET on schematic).
> Verify 3.3 V present on J2 pin 1.

### 3.3 Flash minimal firmware

Flash a minimal blinky / power-on firmware that:
1. Initialises all power rails via `SystemClock_Config()`
2. Toggles an available GPIO at 1 Hz (e.g. PD0 = CAM_PWDN line as LED proxy)
3. Outputs `"BOOT OK\r\n"` on USART3 at 115200 baud

```bash
openocd -f interface/stlink.cfg -f target/stm32h7x.cfg \
  -c "program build/blinky.elf verify reset exit"
```

- [ ] Flash completes with `verified OK`.
- [ ] Board does not reset unexpectedly after programming.

---

## §4 — UART Debug Verification

Connect USB-UART adapter:
- Adapter TX → J3 DBG_RX (U2 PD9)
- Adapter RX → J3 DBG_TX (U2 PD8)
- Adapter GND → J3 GND

Open serial terminal: 115200 baud, 8N1, no flow control.

- [ ] Terminal shows `"BOOT OK"` on reset.
- [ ] Output is clean (no garbled characters → correct baud rate and clock config).

> If garbled: STM32H743 clock may be incorrect. Verify SystemCoreClock = 400 MHz or 480 MHz
> as configured. Recalculate USART3 BRR.

---

## §5 — Clock Verification (XCLK for OV5640)

Probe TP8 (XCLK_3V, MCO1 output on U2.PA8):

- [ ] Frequency = **24.000 MHz ± 100 ppm** (verify with scope measure function).
- [ ] Duty cycle = 48–52%.
- [ ] Amplitude = 3.2–3.4 V (3.3 V LVTTL output).

Then probe the U1 XCLK pad (after U7 level translator):

- [ ] Frequency = same 24 MHz.
- [ ] Amplitude = 2.7–2.9 V (2.8 V level).

> If amplitude after U7 is wrong: check U7 VCCA (3.3 V) and VCCB (2.8 V) power pins.
> If frequency is wrong: recheck MCO1 prescaler in firmware clock config.

---

## §6 — I2C Scan (OV5640 detection)

Firmware step: run a full I2C4 address scan (0x00–0x7F) and print found addresses
to UART.

OV5640 expected address: **0x3C** (7-bit).

```c
// Pseudocode
for (addr = 1; addr < 127; addr++) {
    if (HAL_I2C_IsDeviceReady(&hi2c4, addr << 1, 1, 10) == HAL_OK)
        printf("Found: 0x%02X\r\n", addr);
}
```

- [ ] UART shows `Found: 0x3C`.
- [ ] No other unexpected addresses (if FPC module has other ICs, they will appear too).

> If 0x3C not found:
> 1. Check VCC_2V8 is present on OV5640 AVDD / DOVDD.
> 2. Check CAM_PWDN is LOW (camera enabled).
> 3. Check CAM_RESET is HIGH (out of reset).
> 4. Check SCCB pull-ups (2.2 kΩ to VCC_2V8 on U8 side 2).
> 5. Probe SDA/SCL with oscilloscope — verify clock transitions (400 kHz).
> 6. Check PCA9306 U8 enable pin (OE must be HIGH = enabled).

---

## §7 — OV5640 Register Init

Write the following registers via I2C4 to confirm write/read-back:

| Register | Address | Write value | Read-back expected |
|----------|---------|-------------|-------------------|
| Chip ID high | 0x300A | — | 0x56 |
| Chip ID low | 0x300B | — | 0x40 |
| System control | 0x3008 | 0x82 (soft reset) | — |
| System control | 0x3008 | 0x02 (normal) | 0x02 |

```c
// Read chip ID
uint8_t id_h, id_l;
HAL_I2C_Mem_Read(&hi2c4, 0x3C<<1, 0x300A, I2C_MEMADD_SIZE_16BIT, &id_h, 1, 100);
HAL_I2C_Mem_Read(&hi2c4, 0x3C<<1, 0x300B, I2C_MEMADD_SIZE_16BIT, &id_l, 1, 100);
printf("OV5640 ID: 0x%02X%02X\r\n", id_h, id_l);  // Expect: 0x5640
```

- [ ] UART shows `OV5640 ID: 0x5640`.
- [ ] Soft reset completes (poll 0x3008 bit 7 clears within 2 ms).

> If ID reads 0x0000 or 0xFFFF: I2C writes failing. Check SCCB signal integrity.
> If ID reads wrong value: wrong sensor fitted, or address conflict.

---

## §8 — DCMI Capture Test

Program the OV5640 with the SVGA (800×600) YUV422 test pattern init sequence
(available in OV5640 driver source — ArduCam or OpenMV provide open-source init arrays).

Enable STM32H743 DCMI in continuous mode, DMA to a SRAM buffer.

- [ ] DCMI PIXCLK toggling at 24 MHz (probe U2.PA6).
- [ ] HSYNC and VSYNC signals present (probe U2.PA4 and U2.PB7).
- [ ] DMA transfer completes without error (HAL_DCMI callback fired).
- [ ] Frame buffer in SRAM contains non-zero data.
- [ ] Dump frame buffer via UART or SWD memory read — verify colour bar pattern.

> If DCMI DMA stalls: check DCMI clock is from HCLK, not divided too low.
> STM32H743 DCMI requires PCLK from sensor ≤ HCLK/2.
> At 480 MHz HCLK, max PIXCLK = 240 MHz. OV5640 PIXCLK max = 48 MHz — well within spec.

---

## §9 — USB Enumeration

Replace bench PSU with a real USB-C cable to a PC. The board now gets power from USB.

Flash firmware with USB CDC (Virtual COM Port) class using STM32 USB library.

- [ ] Windows Device Manager shows new COM port under "Ports (COM & LPT)".
- [ ] Linux `dmesg` shows: `usb X-X: new high-speed USB device number N`.
  - If full-speed only: USB3300 PHY is not initialised — check ULPI interface in firmware.
- [ ] Open COM port — UART messages appear (confirms USB CDC bulk transfer works).
- [ ] Transfer a test file (> 1 MB) — verify USB HS throughput > 20 MB/s.

> If device not recognised: check USB3300 RESETB deasserted in firmware.
> If only full-speed: verify ULPI clock (24 MHz to USB3300 CLKIN).
> If no device at all: check D+/D− not swapped (J1 orientation), check ESD diode D1.

---

## §10 — LED PWM Test

Firmware: configure TIM1 CH1–CH4 in PWM mode, duty cycle 50%, frequency 1 kHz.

- [ ] All 4 LEDs illuminate.
- [ ] Each LED can be individually enabled/disabled (test one at a time).
- [ ] Sweep duty cycle 0–100% — brightness varies smoothly (no flickering).
- [ ] Probe LED cathode (MOSFET drain) — clean square wave at 1 kHz.
- [ ] LED current at 50% duty = ~10 mA per LED (measure with ammeter in 5V line).

> If LED does not turn on: check MOSFET gate voltage (should be 3.3 V × duty cycle).
> If LED is always on: MOSFET Vgs(th) not reached — check gate drive from MCU.
> If flickering: gate resistor R_G missing or wrong value.

---

## §11 — Full System Integration Test

- [ ] Stream SVGA (800×600) YUV422 at 30 fps via USB CDC to a PC.
  Expected USB bandwidth: 800×600×2×30 = 28.8 MB/s — within USB HS 480 Mbps limit.
- [ ] Enable LED ring during streaming — verify no DCMI glitches (PWM noise).
- [ ] Run for 10 minutes continuous — board temperature at U2 < 60 °C, U4 < 70 °C.
- [ ] SWD debug connection remains stable during USB streaming.

---

## §12 — Known Issues Log

*(Update this section during bring-up)*

| # | Issue | Root cause | Fix |
|---|-------|-----------|-----|
| — | — | — | — |
