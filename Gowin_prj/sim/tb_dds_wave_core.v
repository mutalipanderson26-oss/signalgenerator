`timescale 1ns / 1ps

// Testbench for the current DDS core in src/hs_ad_da.v.
// The FPGA logic clock is 50 MHz and sample_ce updates the DDS/DAC at 10 MHz.

module tb_dds_wave_core;

localparam integer CLK_PERIOD_NS = 20;
localparam integer SAMPLE_CLK_HZ = 10000000;
localparam integer FREQ_HZ       = 1000000;
localparam [31:0] FREQ_WORD =
    ((FREQ_HZ * 64'd4294967296) + (SAMPLE_CLK_HZ / 2)) / SAMPLE_CLK_HZ;

localparam [3:0] WAVE_SINE     = 4'd0;
localparam [3:0] WAVE_SQUARE   = 4'd1;
localparam [3:0] WAVE_TRIANGLE = 4'd2;
localparam [3:0] WAVE_SAW_UP   = 4'd3;
localparam [3:0] WAVE_SAW_DN   = 4'd4;
localparam [3:0] WAVE_DC       = 4'd5;
localparam [3:0] WAVE_NOISE    = 4'd6;
localparam [3:0] WAVE_PULSE    = 4'd7;

reg         clk;
reg         rst_n;
reg  [3:0]  wave_sel;
reg  [2:0]  sample_div;
wire        sample_ce;
wire        dac_clk_i;
wire [9:0]  sine_addr;
wire [7:0]  sine_data;
wire        da_clk;
wire [7:0]  da_data;
integer     csv_fd;
integer     sample_idx;
integer     analog_mv;

always #(CLK_PERIOD_NS / 2) clk = ~clk;

assign sample_ce = (sample_div == 3'd0);
assign dac_clk_i = (sample_div >= 3'd2) && (sample_div < 3'd4);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        sample_div <= 3'd0;
    else if (sample_div == 3'd4)
        sample_div <= 3'd0;
    else
        sample_div <= sample_div + 1'b1;
end

sine_lut_1024 u_sine_lut (
    .addr (sine_addr),
    .data (sine_data)
);

dds_wave_core dut (
    .clk              (clk),
    .rst_n            (rst_n),
    .sample_ce        (sample_ce),
    .dac_clk_i        (dac_clk_i),
    .enable           (1'b1),
    .invert           (1'b0),
    .wave_sel         (wave_sel),
    .fixed_freq_word  (FREQ_WORD),
    .sweep_enable     (1'b0),
    .sweep_start_word (32'd0),
    .sweep_stop_word  (32'd0),
    .sweep_step_word  (32'd0),
    .sweep_update_div (32'd0),
    .phase_offset     (32'd0),
    .code_min         (8'd153),
    .code_max         (8'd102),
    .duty_u16         (16'd32768),
    .sine_data        (sine_data),
    .sine_addr        (sine_addr),
    .da_clk           (da_clk),
    .da_data          (da_data)
);

initial begin
    clk        = 1'b0;
    rst_n      = 1'b0;
    wave_sel   = WAVE_SINE;
    sample_div = 3'd0;
    sample_idx = 0;

    $dumpfile("sim/tb_dds_wave_core.vcd");
    $dumpvars(0, tb_dds_wave_core);

    csv_fd = $fopen("sim/tb_dds_wave_core.csv", "w");
    $fwrite(csv_fd,
        "sample,time_ns,wave_sel,sine_addr,sine_data,da_data,analog_mv\n");

    repeat (5) @(posedge clk);
    rst_n = 1'b1;

    run_wave(WAVE_SINE,     120);
    run_wave(WAVE_SQUARE,   120);
    run_wave(WAVE_TRIANGLE, 120);
    run_wave(WAVE_SAW_UP,   120);
    run_wave(WAVE_SAW_DN,   120);
    run_wave(WAVE_NOISE,    120);
    run_wave(WAVE_PULSE,    120);
    run_wave(WAVE_DC,        40);

    $fclose(csv_fd);
    $finish;
end

always @(posedge clk) begin
    if (rst_n && sample_ce) begin
        analog_mv = 5000 - ((da_data * 10000 + 127) / 255);
        $fwrite(csv_fd, "%0d,%0t,%0d,%0d,%0d,%0d,%0d\n",
            sample_idx, $time, wave_sel, sine_addr, sine_data,
            da_data, analog_mv);
        sample_idx = sample_idx + 1;
    end
end

task run_wave;
    input [3:0] next_wave;
    input integer sample_count;
    integer n;
    begin
        rst_n    = 1'b0;
        wave_sel = next_wave;
        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        for (n = 0; n < sample_count; n = n + 1)
            @(posedge sample_ce);
    end
endtask

endmodule
