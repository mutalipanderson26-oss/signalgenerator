transcript file sim/modelsim_dds_wave.log

if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

vlog -work work +acc src/sine_lut_1024.v src/hs_ad_da.v sim/tb_dds_wave_core.v
vsim -voptargs=+acc work.tb_dds_wave_core

add wave -divider "Testbench"
add wave -radix unsigned sim:/tb_dds_wave_core/wave_sel
add wave -radix unsigned sim:/tb_dds_wave_core/sample_idx

add wave -divider "Sine ROM"
add wave -radix unsigned sim:/tb_dds_wave_core/sine_addr
add wave -radix unsigned sim:/tb_dds_wave_core/sine_data

add wave -divider "DDS output"
add wave sim:/tb_dds_wave_core/da_clk
add wave -radix unsigned sim:/tb_dds_wave_core/da_data

add wave -divider "DDS internal"
add wave -radix hexadecimal sim:/tb_dds_wave_core/dut/phase_acc
add wave -radix hexadecimal sim:/tb_dds_wave_core/dut/phase_now
add wave -radix unsigned sim:/tb_dds_wave_core/dut/raw_sample
add wave -radix unsigned sim:/tb_dds_wave_core/dut/scaled_code

run -all
wave zoom full
