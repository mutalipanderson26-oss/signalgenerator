# DDS 仿真说明

仿真顶层：

```text
tb_dds_wave_core
```

需要加入仿真的 Verilog 文件：

```text
sim/tb_dds_wave_core.v
src/hs_ad_da.v
```

仿真会依次切换这些波形：

```text
sine -> square -> triangle -> saw up -> saw down -> pulse
```

输出文件：

```text
sim/tb_dds_wave_core.vcd
sim/tb_dds_wave_core.csv
```

重点观察信号：

```text
wave_sel
sine_addr
sine_data
da_data
```

如果用 GTKWave，打开 `tb_dds_wave_core.vcd`；如果用 Excel 或 MATLAB，打开 `tb_dds_wave_core.csv`。
