@echo off
cd /d "%~dp0\.."
vsim -do sim\modelsim_dds_wave.do
