# Gowin FPGA 多功能信号源

基于高云 `GW5AT-60B` FPGA 和外接 AD9708 兼容高速 DAC 模块实现的多功能数字信号源。

## 主要功能

- 正弦波、方波、三角波、上升/下降锯齿波、噪声、脉冲波和直流输出
- 普通波形频率范围：100 Hz～1 MHz
- 脉冲波推荐频率上限：200 kHz
- 编码器调节频率、波形幅度和直流偏置
- 矩阵按键选择频率/幅度步长并调节脉冲占空比
- 数码管显示频率和幅度步长档位
- 通过 J7 输出 8 位 DAC 数据和 PCLK
- 支持 ModelSim 仿真和 Gowin GAO 在线逻辑分析

## 工程入口

使用 Gowin FPGA Designer 打开：

```text
Gowin_prj/Gowin_prj.gprj
```

目标器件：

```text
GW5AT-LV60PG484AC1/I0
```

主要文件：

| 文件 | 作用 |
|---|---|
| `Gowin_prj/src/hs_ad_da.v` | DDS、波形生成、幅度偏置运算和 DAC 接口 |
| `Gowin_prj/src/panel_control.v` | 开关、矩阵按键、编码器和数码管控制 |
| `Gowin_prj/src/sine_lut_1024.v` | 1024 地址正弦查找表 |
| `Gowin_prj/src/Gowin_prj.cst` | FPGA 引脚约束 |
| `Gowin_prj/src/Gowin_prj.sdc` | 时钟与时序约束 |
| `Gowin_prj/sim/tb_dds_wave_core.v` | ModelSim 测试平台 |

## 硬件连接

FPGA 扩展板 J7 的 `D0～D7`、`PCLK` 和 `GND` 接到高速 AD/DA 模块对应引脚，示波器连接 DAC SMA 输出。FPGA 与 DAC 模块必须共地。

当前主工程使用：

- 50 MHz FPGA 主逻辑时钟
- 10 MHz DAC 数据更新率
- 25 MHz ADC 时钟（ADC 数据暂未用于闭环）

## 使用说明

1. 打开 `Gowin_prj.gprj`。
2. 依次运行 Synthesize、Place & Route 和 Generate Bitstream。
3. 使用 Gowin Programmer 下载生成的 `.fs` 文件。
4. 先选择低频正弦波验证 DAC 连接，再逐步提高输出频率。

完整的设计原理、调试记录和答辩参考见：

- [项目总结报告.md](项目总结报告.md)
- [详细答辩纲要](Gowin_prj/DEFENSE_OUTLINE_DETAILED.md)
- [面板与引脚说明](Gowin_prj/PANEL_PIN_CONFIG.md)
