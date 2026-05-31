# Panel Pin Configuration

Target project: `Gowin_prj`  
Device: `GW5AT-60B / PBGA484A`  
Top module: `hs_ad_da`

## Control Rule

| Control | FPGA port | Function |
|---|---:|---|
| BUT0 | `but[0]` | Select sine wave |
| BUT1 | `but[1]` | Select square wave |
| BUT2 | `but[2]` | Select triangle wave |
| BUT3 | `but[3]` | Select rising sawtooth |
| BUT4 | `but[4]` | Select falling sawtooth |
| BUT5 | `but[5]` | Select DC output |
| BUT6 | `but[6]` | Select noise output |
| BUT7 | `but[7]` | Select pulse wave |
| J1 rotate | `enc1_a`, `enc1_b` | Adjust output frequency |
| J1 press | `enc1_sw` | Increase pulse-wave duty by 10% |
| J2 rotate | `enc2_a`, `enc2_b` | Adjust output amplitude |
| J2 press | `enc2_sw` | Decrease pulse-wave duty by 10% |

Buttons and encoder press signals are treated as active-low in `src/panel_control.v`.

## Extension Board To FPGA Pins

| Board signal | Connector / FPGA net from schematic | Package pin | FPGA port |
|---|---|---:|---|
| BUT0 | IOL29A | E2 | `but[0]` |
| BUT1 | IOL31A | G1 | `but[1]` |
| BUT2 | IOL27A | E1 | `but[2]` |
| BUT3 | IOL31B | F1 | `but[3]` |
| BUT4 | IOL23B | A1 | `but[4]` |
| BUT5 | IOL25B | B2 | `but[5]` |
| BUT6 | IOL25A | C2 | `but[6]` |
| BUT7 | IOL29B | D2 | `but[7]` |
| J1 PulseA_1 | IOB130B | U15 | `enc1_a` |
| J1 PulseB_1 | IOB134A | U16 | `enc1_b` |
| J1 L/R_1 | IOB132A | T15 | `enc1_sw` |
| J2 PulseA_2 | IOB146B | R14 | `enc2_a` |
| J2 PulseB_2 | IOB138A | N13 | `enc2_b` |
| J2 L/R_2 | IOB136A | P16 | `enc2_sw` |

## Existing AD/DA Pins

| FPGA port | Package pin | Note |
|---|---:|---|
| `sys_clk` | F13 | 50 MHz system clock input |
| `sys_rst_n` | D1 | Reset input |
| `da_clk` | C18 | DAC clock |
| `da_data[0]` | E19 | DAC data |
| `da_data[1]` | N17 | DAC data |
| `da_data[2]` | V18 | DAC data |
| `da_data[3]` | R17 | DAC data |
| `da_data[4]` | F20 | DAC data |
| `da_data[5]` | T18 | DAC data |
| `da_data[6]` | E22 | DAC data |
| `da_data[7]` | P17 | DAC data |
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

J1 frequency steps are: 100 Hz, 200 Hz, 500 Hz, 1 kHz, 2 kHz, 5 kHz, 10 kHz, 20 kHz, 50 kHz, 100 kHz, 200 kHz, 500 kHz, 1 MHz, 2 MHz, 5 MHz, 10 MHz.

J2 amplitude steps are approximately: 0.2 Vpp, 0.5 Vpp, 1 Vpp, 2 Vpp, 3 Vpp, 5 Vpp, 8 Vpp, 10 Vpp, assuming the original AD9708 output chain is close to -5 V to +5 V.
