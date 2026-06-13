# Panel Pin Configuration

Target project: `Gowin_prj`  
Device: `GW5AT-60B / PBGA484A`  
Top module: `hs_ad_da`

## Control Rule

| Control | FPGA port | Function |
|---|---:|---|
| SW0 | `sw[0]` | DC offset sign: 0 positive, 1 negative |
| SW1 | `sw[1]` | Select sine wave |
| SW2 | `sw[2]` | Select square wave |
| SW3 | `sw[3]` | Select triangle wave |
| SW4 | `sw[4]` | Select rising sawtooth |
| SW5 | `sw[5]` | Select falling sawtooth |
| SW6 | `sw[6]` | Select noise output |
| SW7 | `sw[7]` | Select pulse wave |
| SW1..SW7 all off | `sw[7:1] == 0` | DC output |
| Matrix key0..key3 | `key_col`, `key_row` | Frequency step: 100 Hz / 1 kHz / 10 kHz / 100 kHz |
| Matrix key4..key7 | `key_col`, `key_row` | Amplitude step: 0.01 V / 0.1 V / 1 V / 10 V |
| Matrix key8 | `key_col`, `key_row` | Pulse duty +10% |
| Matrix key9 | `key_col`, `key_row` | Pulse duty -10% |
| J1 rotate | `enc1_a`, `enc1_b` | Adjust output frequency with selected step |
| J1 press | `enc1_sw` | Reset frequency to 1 kHz |
| J2 rotate | `enc2_a`, `enc2_b` | Adjust output amplitude with selected step |
| J2 press | `enc2_sw` | Reset amplitude to 1 V |
| 7-segment digit 2 | `dig[1]`, `seg[7:0]` | Frequency step grade, 1..4 |
| 7-segment digit 4 | `dig[3]`, `seg[7:0]` | Amplitude step grade, 1..4 |

SW0..SW7 are treated as active-high. If multiple waveform switches are on, the higher-numbered switch wins. The 4x4 matrix keyboard uses active-low columns while each row is scanned low. Encoder press signals are treated as active-low in `src/panel_control.v`.

## Extension Board To FPGA Pins

| Board signal | Connector / FPGA net from schematic | Package pin | FPGA port |
|---|---|---:|---|
| SW0 | SW0 | M2 | `sw[0]` |
| SW1 | SW1 | K3 | `sw[1]` |
| SW2 | SW2 | K4 | `sw[2]` |
| SW3 | SW3 | L5 | `sw[3]` |
| SW4 | SW4 | M3 | `sw[4]` |
| SW5 | SW5 | L3 | `sw[5]` |
| SW6 | SW6 | J4 | `sw[6]` |
| SW7 | SW7 | L4 | `sw[7]` |
| Matrix col0 | IOL29A | E2 | `key_col[0]` |
| Matrix col1 | IOL31A | G1 | `key_col[1]` |
| Matrix col2 | IOL27A | E1 | `key_col[2]` |
| Matrix col3 | IOL31B | F1 | `key_col[3]` |
| Matrix row0 | IOL23B | A1 | `key_row[0]` |
| Matrix row1 | IOL25B | B2 | `key_row[1]` |
| Matrix row2 | IOL25A | C2 | `key_row[2]` |
| Matrix row3 | IOL29B | D2 | `key_row[3]` |
| J1 PulseA_1 | IOB130B | U15 | `enc1_a` |
| J1 PulseB_1 | IOB134A | U16 | `enc1_b` |
| J1 L/R_1 | IOB132A | T15 | `enc1_sw` |
| J2 PulseA_2 | IOB146B | R14 | `enc2_a` |
| J2 PulseB_2 | IOB138A | N13 | `enc2_b` |
| J2 L/R_2 | IOB136A | P16 | `enc2_sw` |
| 7-seg a | SEG0 | K16 | `seg[0]` |
| 7-seg b | SEG1 | L16 | `seg[1]` |
| 7-seg c | SEG2 | H20 | `seg[2]` |
| 7-seg d | SEG3 | G20 | `seg[3]` |
| 7-seg e | SEG4 | J22 | `seg[4]` |
| 7-seg f | SEG5 | K17 | `seg[5]` |
| 7-seg g | SEG6 | H22 | `seg[6]` |
| 7-seg dp | SEG7 | M15 | `seg[7]` |
| Digit 1 | DIG0 | J17 | `dig[0]` |
| Digit 2 | DIG1 | L13 | `dig[1]` |
| Digit 3 | DIG2 | M22 | `dig[2]` |
| Digit 4 | DIG3 | N22 | `dig[3]` |

`dig[2]` and `dig[3]` use SSPI dual-purpose pins on this device, so `impl/Gowin_prj_process_config.json` sets `"SSPI" : true` to allow them as regular IO.

## J7 External DAC Output Pins

The original AD/DA example pins have been remapped to the J7 connector so an external AD9708/3PD9708-style DAC module can be wired out with Dupont wires or an IDC breakout. J7 is the camera-style connector whose silk table includes `D0..D7`, `PCLK`, `3.3V`, and `GND`.

For the ALIENTEK/正点原子 ATK-HS-ADDA module, the manual says the module connector uses `VCC = 5V`, while the digital IO standard is `3.3-V LVCMOS`. Therefore, connect J7 data/clock/GND to the module, but power the module `VCC` from a 5 V supply and tie grounds together.

The current hardware bring-up build exports a 10 MHz `da_clk` on J7 `PCLK`. The DDS data path is slowed together with this clock. This is a practical setting for loose Dupont wiring; after the DAC output is stable, the divider in `src/hs_ad_da.v` can be reduced or removed for a higher sample clock.

| FPGA port | J7 silk signal | Package pin | Connect to DAC module |
|---|---|---:|---|
| `da_clk` | PCLK | W19 | ATK pin 16 `DA_CLK` |
| `da_data[0]` | D0 | U21 | ATK pin 17 `DA_DATA[0]` |
| `da_data[1]` | D1 | V22 | ATK pin 18 `DA_DATA[1]` |
| `da_data[2]` | D2 | W21 | ATK pin 19 `DA_DATA[2]` |
| `da_data[3]` | D3 | AA20 | ATK pin 20 `DA_DATA[3]` |
| `da_data[4]` | D4 | AA21 | ATK pin 21 `DA_DATA[4]` |
| `da_data[5]` | D5 | T21 | ATK pin 22 `DA_DATA[5]` |
| `da_data[6]` | D6 | Y19 | ATK pin 23 `DA_DATA[6]` |
| `da_data[7]` | D7 | V19 | ATK pin 24 `DA_DATA[7]` |
| Ground | GND | board ground | ATK pin 2 or 4 `GND` |
| Power | external 5 V | external supply | ATK pin 1 `VCC` |

## Other Existing AD/DA Pins

These ADC pins still keep the original example mapping. They are not needed for DAC-only waveform output through J7.

| FPGA port | Package pin | Note |
|---|---:|---|
| `sys_clk` | F13 | 50 MHz system clock input |
| `sys_rst_n` | D1 | Reset input |
| `ad_clk` | AA18 | ADC clock |
| `ad_data[0]` | N14 | ADC data |
| `ad_data[1]` | F19 | ADC data |
| `ad_data[2]` | P15 | ADC data |
| `ad_data[3]` | R19 | ADC data |
| `ad_data[4]` | R16 | ADC data |
| `ad_data[5]` | V17 | ADC data |
| `ad_data[6]` | P14 | ADC data |
| `ad_data[7]` | W15 | ADC data |
| `ad_otr` | U18 | ADC over-range |
| `beep` | A13 | Fixed low, buzzer disabled |

## Runtime Tables

Frequency is adjusted continuously by J1 and clamped from 100 Hz to 1 MHz in the external-DAC bring-up build. The selected step is chosen by key0..key3:

| Grade shown on digit 2 | Key | Frequency step |
|---:|---:|---:|
| 1 | key0 | 100 Hz |
| 2 | key1 | 1 kHz |
| 3 | key2 | 10 kHz |
| 4 | key3 | 100 kHz |

Amplitude is adjusted continuously by J2 and clamped from 0.01 V to 10 V. The selected step is chosen by key4..key7:

| Grade shown on digit 4 | Key | Amplitude step |
|---:|---:|---:|
| 1 | key4 | 0.01 V |
| 2 | key5 | 0.1 V |
| 3 | key6 | 1 V |
| 4 | key7 | 10 V |

The sine lookup now uses a 10-bit phase address, giving 1024 effective sine points per full cycle. The old 256-point Gowin pROM file is disabled in the project because the DDS now instantiates `src/sine_lut_1024.v`.
