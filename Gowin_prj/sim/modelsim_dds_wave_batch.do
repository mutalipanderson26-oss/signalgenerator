transcript file sim/modelsim_dds_wave_batch.log

if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

vlog -work work +acc src/sine_lut_1024.v src/hs_ad_da.v sim/tb_dds_wave_core.v
vsim -c -voptargs=+acc work.tb_dds_wave_core
run -all
quit -f
