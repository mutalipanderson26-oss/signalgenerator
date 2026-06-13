//File Title: Timing Constraints file
//60K basic board system clock: 50 MHz
//
// Clock tree used by the signal-source top:
//   sys_clk -> Gowin_PLL -> clk_25m -> ad_clk
//                       \-> clk_50m -> da_clk, DDS, DA data

create_clock -name sys_clk -period 20.000 -waveform {0.000 10.000} [get_ports {sys_clk}]

// PLL outputs. GowinSynthesis renames the top-level wires clk_25m/clk_50m
// to ad_clk_d/da_clk_d in the post-synthesis netlist.
create_generated_clock -name clk_25m -source [get_ports {sys_clk}] -master_clock sys_clk -divide_by 2 [get_nets {ad_clk_d}]
create_generated_clock -name clk_50m -source [get_ports {sys_clk}] -master_clock sys_clk -divide_by 1 [get_nets {da_clk_d}]

// GAO slow sample clock: 50 MHz / (2 * 500) = 50 kHz.
create_generated_clock -name gao_sample_clk -source [get_nets {da_clk_d}] -master_clock clk_50m -divide_by 1000 [get_nets {gao_sample_clk}]

// GAO/JTAG analyzer clock. This port exists when src/Gowin_prj.rao is enabled.
create_clock -name tck_pad_i -period 25.000 -waveform {0.000 12.500} [get_ports {tck_pad_i}]
set_clock_groups -asynchronous -group [get_clocks {tck_pad_i}] -group [get_clocks {sys_clk}]
set_clock_groups -asynchronous -group [get_clocks {tck_pad_i}] -group [get_clocks {clk_25m}]
set_clock_groups -asynchronous -group [get_clocks {tck_pad_i}] -group [get_clocks {clk_50m}]
set_clock_groups -asynchronous -group [get_clocks {tck_pad_i}] -group [get_clocks {gao_sample_clk}]

// ad_clk and da_clk are direct OBUF exports of ad_clk_d/da_clk_d, so the
// internal PLL clock constraints above are enough for this design.
