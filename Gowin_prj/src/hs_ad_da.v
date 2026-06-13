// Multi-function DDS signal source for the Gowin 60K AD/DA example project.
// Drop-in top-level replacement for the original hs_ad_da.v ports.
//
// Wave selection is driven by the extension-board controls. SW0 selects the
// sign of the DC offset. SW1..SW7 select sine, square, triangle, rising saw,
// falling saw, noise, and pulse. SW1..SW7 all off means DC output.
//
// Voltage mode:
//   0 Vpp + bias, 1 Vrms + bias, 2 Vmax + bias, 3 Vmin/Vmax, 4 raw DAC code
//
// The 60K basic-board guide says the AD9708/3PD9708 analog chain outputs
// about -5 V to +5 V, with DAC code 0 -> +5 V and 255 -> -5 V.

module hs_ad_da #(
    parameter [3:0]  WAVE_SEL          = 4'd1,
    parameter integer SAMPLE_CLK_HZ    = 10000000,
    parameter integer FREQ_HZ          = 1000000,
    parameter         USE_PHASE_INC    = 1'b0,
    parameter [31:0] PHASE_INC         = 32'd85899,
    parameter integer PHASE_OFFSET_DEG = 0,

    parameter         SWEEP_ENABLE     = 1'b0,
    parameter integer SWEEP_START_HZ   = 100,
    parameter integer SWEEP_STOP_HZ    = 1000000,
    parameter integer SWEEP_STEP_HZ    = 100,
    parameter [31:0] SWEEP_UPDATE_DIV  = 32'd50000,

    parameter [2:0]  VOLT_MODE         = 3'd0,
    parameter integer ANALOG_MIN_MV    = -5000,
    parameter integer ANALOG_MAX_MV    = 5000,
    parameter         DAC_OUTPUT_INVERTED = 1'b1,
    parameter integer VBIAS_MV         = 0,
    parameter integer VPP_MV           = 1000,
    parameter integer VRMS_MV          = 353,
    parameter integer VMAX_MV          = 500,
    parameter integer VMIN_MV          = -500,
    parameter integer CODE_MIN         = 0,
    parameter integer CODE_MAX         = 255,

    parameter integer DUTY_PERMILLE    = 500,
    parameter         OUTPUT_ENABLE    = 1'b1,
    parameter         OUTPUT_INVERT    = 1'b0
)(
    input            sys_clk,
    input            sys_rst_n,

    input  [7:0]     sw,
    input  [3:0]     key_col,
    output [3:0]     key_row,
    input            enc1_a,
    input            enc1_b,
    input            enc1_sw,
    input            enc2_a,
    input            enc2_b,
    input            enc2_sw,

    output [7:0]     seg,
    output [3:0]     dig,

    output           da_clk,
    output [7:0]     da_data,

    input  [7:0]     ad_data,
    input            ad_otr,
    output           ad_clk,
    output           beep
);

localparam [3:0] WAVE_SINE     = 4'd0;
localparam [3:0] WAVE_SQUARE   = 4'd1;
localparam [3:0] WAVE_TRIANGLE = 4'd2;
localparam [3:0] WAVE_SAW_UP   = 4'd3;
localparam [3:0] WAVE_SAW_DN   = 4'd4;
localparam [3:0] WAVE_DC       = 4'd5;
localparam [3:0] WAVE_NOISE    = 4'd6;
localparam [3:0] WAVE_PULSE    = 4'd7;

localparam [2:0] VOLT_VPP      = 3'd0;
localparam [2:0] VOLT_RMS      = 3'd1;
localparam [2:0] VOLT_MAX      = 3'd2;
localparam [2:0] VOLT_MIN_MAX  = 3'd3;
localparam [2:0] VOLT_CODE     = 3'd4;

function [31:0] freq_to_word;
    input integer freq_hz;
    input integer sample_hz;
    reg [63:0] num;
    begin
        num = (freq_hz * 64'd4294967296) + (sample_hz / 2);
        freq_to_word = num / sample_hz;
    end
endfunction

function [31:0] phase_deg_to_word;
    input integer deg;
    integer norm_deg;
    reg [63:0] num;
    begin
        norm_deg = deg % 360;
        if (norm_deg < 0)
            norm_deg = norm_deg + 360;
        num = (norm_deg * 64'd4294967296) + 180;
        phase_deg_to_word = num / 360;
    end
endfunction

function integer rms_to_peak_mv;
    input [3:0] wave_sel;
    input integer rms_mv;
    begin
        case (wave_sel)
            WAVE_SQUARE,
            WAVE_PULSE:
                rms_to_peak_mv = rms_mv;
            WAVE_TRIANGLE,
            WAVE_SAW_UP,
            WAVE_SAW_DN:
                rms_to_peak_mv = (rms_mv * 1732 + 500) / 1000;
            default:
                rms_to_peak_mv = (rms_mv * 1414 + 500) / 1000;
        endcase
    end
endfunction

function integer voltage_min_mv;
    input [2:0] mode;
    input [3:0] wave_sel;
    input integer bias_mv;
    input integer vpp_mv;
    input integer rms_mv;
    input integer vmax_mv;
    input integer vmin_mv;
    integer peak_mv;
    begin
        peak_mv = rms_to_peak_mv(wave_sel, rms_mv);
        case (mode)
            VOLT_RMS:
                voltage_min_mv = bias_mv - peak_mv;
            VOLT_MAX:
                voltage_min_mv = (2 * bias_mv) - vmax_mv;
            VOLT_MIN_MAX:
                voltage_min_mv = vmin_mv;
            default:
                voltage_min_mv = bias_mv - (vpp_mv / 2);
        endcase
    end
endfunction

function integer voltage_max_mv;
    input [2:0] mode;
    input [3:0] wave_sel;
    input integer bias_mv;
    input integer vpp_mv;
    input integer rms_mv;
    input integer vmax_mv;
    input integer vmin_mv;
    integer peak_mv;
    begin
        peak_mv = rms_to_peak_mv(wave_sel, rms_mv);
        case (mode)
            VOLT_RMS:
                voltage_max_mv = bias_mv + peak_mv;
            VOLT_MAX:
                voltage_max_mv = vmax_mv;
            VOLT_MIN_MAX:
                voltage_max_mv = vmax_mv;
            default:
                voltage_max_mv = bias_mv + (vpp_mv / 2);
        endcase
    end
endfunction

function integer min_int;
    input integer a;
    input integer b;
    begin
        min_int = (a < b) ? a : b;
    end
endfunction

function integer max_int;
    input integer a;
    input integer b;
    begin
        max_int = (a > b) ? a : b;
    end
endfunction

function integer clamp_mv;
    input integer mv;
    begin
        if (mv < ANALOG_MIN_MV)
            clamp_mv = ANALOG_MIN_MV;
        else if (mv > ANALOG_MAX_MV)
            clamp_mv = ANALOG_MAX_MV;
        else
            clamp_mv = mv;
    end
endfunction

function integer mv_to_code;
    input integer mv;
    integer limited_mv;
    integer span_mv;
    integer numerator_mv;
    begin
        limited_mv = clamp_mv(mv);
        span_mv = ANALOG_MAX_MV - ANALOG_MIN_MV;
        if (span_mv <= 0) begin
            mv_to_code = 128;
        end else begin
            if (DAC_OUTPUT_INVERTED)
                numerator_mv = ANALOG_MAX_MV - limited_mv;
            else
                numerator_mv = limited_mv - ANALOG_MIN_MV;
            mv_to_code = (numerator_mv * 255 + (span_mv / 2)) / span_mv;
        end
    end
endfunction

function integer clamp_code;
    input integer code;
    begin
        if (code < 0)
            clamp_code = 0;
        else if (code > 255)
            clamp_code = 255;
        else
            clamp_code = code;
    end
endfunction

function [15:0] duty_to_u16;
    input integer duty_permille;
    begin
        if (duty_permille <= 0)
            duty_to_u16 = 16'd1;
        else if (duty_permille >= 1000)
            duty_to_u16 = 16'hffff;
        else
            duty_to_u16 = (duty_permille * 65535 + 500) / 1000;
    end
endfunction

localparam [31:0] FIXED_FREQ_WORD =
    USE_PHASE_INC ? PHASE_INC : freq_to_word(FREQ_HZ, SAMPLE_CLK_HZ);
localparam [31:0] SWEEP_START_WORD = freq_to_word(SWEEP_START_HZ, SAMPLE_CLK_HZ);
localparam [31:0] SWEEP_STOP_WORD  = freq_to_word(SWEEP_STOP_HZ, SAMPLE_CLK_HZ);
localparam [31:0] SWEEP_STEP_WORD  = freq_to_word(SWEEP_STEP_HZ, SAMPLE_CLK_HZ);
localparam [31:0] PHASE_OFFSET_WORD = phase_deg_to_word(PHASE_OFFSET_DEG);
localparam [15:0] DUTY_U16 = duty_to_u16(DUTY_PERMILLE);

localparam integer RAW_MIN_MV = voltage_min_mv(
    VOLT_MODE, WAVE_SEL, VBIAS_MV, VPP_MV, VRMS_MV, VMAX_MV, VMIN_MV
);
localparam integer RAW_MAX_MV = voltage_max_mv(
    VOLT_MODE, WAVE_SEL, VBIAS_MV, VPP_MV, VRMS_MV, VMAX_MV, VMIN_MV
);
localparam integer ORDERED_MIN_MV = min_int(RAW_MIN_MV, RAW_MAX_MV);
localparam integer ORDERED_MAX_MV = max_int(RAW_MIN_MV, RAW_MAX_MV);
localparam [7:0] MIN_CODE_FROM_MV = mv_to_code(ORDERED_MIN_MV);
localparam [7:0] MAX_CODE_FROM_MV = mv_to_code(ORDERED_MAX_MV);
localparam [7:0] MIN_CODE_FROM_PARAM = clamp_code(CODE_MIN);
localparam [7:0] MAX_CODE_FROM_PARAM = clamp_code(CODE_MAX);
localparam [7:0] OUTPUT_CODE_MIN =
    (VOLT_MODE == VOLT_CODE) ? MIN_CODE_FROM_PARAM : MIN_CODE_FROM_MV;
localparam [7:0] OUTPUT_CODE_MAX =
    (VOLT_MODE == VOLT_CODE) ? MAX_CODE_FROM_PARAM : MAX_CODE_FROM_MV;

wire [9:0] sine_addr;
wire [7:0] sine_data;
wire       clk_50m;
wire       clk_25m;
wire       lock;
wire       rst_n;
wire       dac_sample_ce;
wire [3:0] panel_wave_sel;
wire [31:0] panel_freq_word;
wire [7:0] panel_code_min;
wire [7:0] panel_code_max;
wire [15:0] panel_duty_u16;

assign rst_n  = sys_rst_n & lock;
assign ad_clk = clk_25m;
assign beep   = 1'b0;

// DAC output clock. The FPGA control logic still runs from clk_50m, while the
// external DAC bus is updated at 10 MHz for reliable operation over the J7
// interconnect. A higher sample rate requires a cleaner high-speed connection.
localparam integer DAC_SAMPLE_CLK_HZ = 10000000;
localparam [3:0]  DAC_DIV_MAX        = 4'd4;  // 50 MHz / 5 = 10 MHz
localparam [3:0]  DAC_CLK_RISE_CNT   = 4'd2;
localparam [3:0]  DAC_CLK_FALL_CNT   = 4'd4;

reg [3:0] dac_div_cnt;
reg       dac_clk_slow;

assign dac_sample_ce = (dac_div_cnt == 4'd0);

always @(posedge clk_50m or negedge rst_n) begin
    if (!rst_n) begin
        dac_div_cnt  <= 4'd0;
        dac_clk_slow <= 1'b0;
    end else begin
        if (dac_div_cnt == DAC_DIV_MAX)
            dac_div_cnt <= 4'd0;
        else
            dac_div_cnt <= dac_div_cnt + 1'b1;

        if (dac_div_cnt == DAC_CLK_RISE_CNT)
            dac_clk_slow <= 1'b1;
        else if (dac_div_cnt == DAC_CLK_FALL_CNT)
            dac_clk_slow <= 1'b0;
    end
end

// GAO online analyzer sample clock. This only slows waveform capture and does
// not change the real DDS/DAC clock path.
localparam [31:0] GAO_CLK_HALF_DIV = 32'd500;  // 50 MHz / (2 * 500) = 50 kHz

(* syn_keep = 1, keep = "true" *) reg gao_sample_clk;
reg [31:0] gao_clk_cnt;

always @(posedge clk_50m or negedge rst_n) begin
    if (!rst_n) begin
        gao_clk_cnt    <= 32'd0;
        gao_sample_clk <= 1'b0;
    end else if (gao_clk_cnt >= GAO_CLK_HALF_DIV - 1'b1) begin
        gao_clk_cnt    <= 32'd0;
        gao_sample_clk <= ~gao_sample_clk;
    end else begin
        gao_clk_cnt <= gao_clk_cnt + 1'b1;
    end
end

// The original project PLL outputs 25 MHz and 50 MHz. If you regenerate this
// PLL for 100/125 MHz DA sampling, update SAMPLE_CLK_HZ to match clkout1.
Gowin_PLL u_pll (
    .clkin   (sys_clk),
    .clkout0 (clk_25m),
    .clkout1 (clk_50m),
    .lock    (lock),
    .mdclk   (sys_clk),
    .reset   (~sys_rst_n)
);

panel_control #(
    .SAMPLE_CLK_HZ(DAC_SAMPLE_CLK_HZ)
) u_panel_control (
    .clk       (clk_50m),
    .rst_n     (rst_n),
    .sw        (sw),
    .key_col   (key_col),
    .key_row   (key_row),
    .enc1_a    (enc1_a),
    .enc1_b    (enc1_b),
    .enc1_sw   (enc1_sw),
    .enc2_a    (enc2_a),
    .enc2_b    (enc2_b),
    .enc2_sw   (enc2_sw),
    .wave_sel  (panel_wave_sel),
    .freq_word (panel_freq_word),
    .code_min  (panel_code_min),
    .code_max  (panel_code_max),
    .duty_u16  (panel_duty_u16),
    .seg       (seg),
    .dig       (dig)
);

dds_wave_core u_dds_wave_core (
    .clk              (clk_50m),
    .rst_n            (rst_n),
    .sample_ce        (dac_sample_ce),
    .dac_clk_i        (dac_clk_slow),
    .enable           (OUTPUT_ENABLE),
    .invert           (OUTPUT_INVERT),
    .wave_sel         (panel_wave_sel),
    .fixed_freq_word  (panel_freq_word),
    .sweep_enable     (SWEEP_ENABLE),
    .sweep_start_word (SWEEP_START_WORD),
    .sweep_stop_word  (SWEEP_STOP_WORD),
    .sweep_step_word  (SWEEP_STEP_WORD),
    .sweep_update_div (SWEEP_UPDATE_DIV),
    .phase_offset     (PHASE_OFFSET_WORD),
    .code_min         (panel_code_min),
    .code_max         (panel_code_max),
    .duty_u16         (panel_duty_u16),
    .sine_data        (sine_data),
    .sine_addr        (sine_addr),
    .da_clk           (da_clk),
    .da_data          (da_data)
);

sine_lut_1024 u_sine_lut_1024 (
    .addr (sine_addr),
    .data (sine_data)
);

endmodule

module dds_wave_core(
    input            clk,
    input            rst_n,
    input            sample_ce,
    input            dac_clk_i,
    input            enable,
    input            invert,
    input  [3:0]     wave_sel,
    input  [31:0]    fixed_freq_word,
    input            sweep_enable,
    input  [31:0]    sweep_start_word,
    input  [31:0]    sweep_stop_word,
    input  [31:0]    sweep_step_word,
    input  [31:0]    sweep_update_div,
    input  [31:0]    phase_offset,
    input  [7:0]     code_min,
    input  [7:0]     code_max,
    input  [15:0]    duty_u16,
    input  [7:0]     sine_data,
    output [9:0]     sine_addr,
    output           da_clk,
    output reg [7:0] da_data
);

localparam [3:0] WAVE_SINE     = 4'd0;
localparam [3:0] WAVE_SQUARE   = 4'd1;
localparam [3:0] WAVE_TRIANGLE = 4'd2;
localparam [3:0] WAVE_SAW_UP   = 4'd3;
localparam [3:0] WAVE_SAW_DN   = 4'd4;
localparam [3:0] WAVE_DC       = 4'd5;
localparam [3:0] WAVE_NOISE    = 4'd6;
localparam [3:0] WAVE_PULSE    = 4'd7;

reg [31:0] phase_acc;
reg [15:0] lfsr;
reg [7:0]  raw_sample;

wire [31:0] phase_now = phase_acc + phase_offset;
wire [7:0]  saw_up_sample = phase_now[31:24];
wire [7:0]  saw_dn_sample = ~phase_now[31:24];
wire [7:0]  tri_sample = phase_now[31] ? ~phase_now[30:23] : phase_now[30:23];
wire [7:0]  sqr_sample = phase_now[31] ? 8'hff : 8'h00;
wire [7:0]  pulse_sample = (phase_now[31:16] < duty_u16) ? 8'hff : 8'h00;
wire [7:0]  noise_sample = lfsr[15:8];
wire        code_ascending = (code_max >= code_min);
wire [8:0]  code_span = code_ascending ?
    ({1'b0, code_max} - {1'b0, code_min}) :
    ({1'b0, code_min} - {1'b0, code_max});
wire [7:0]  raw_for_scale = invert ? ~raw_sample : raw_sample;
wire [9:0]  scale_range = {1'b0, code_span} + 10'd1;
wire [17:0] scale_product = {10'd0, raw_for_scale} * {8'd0, scale_range};
wire [8:0]  scaled_delta = scale_product[16:8];
wire [8:0]  scaled_code = code_ascending ?
    ({1'b0, code_min} + scaled_delta) :
    ({1'b0, code_min} - scaled_delta);
wire [7:0]  center_code = ({1'b0, code_min} + {1'b0, code_max}) >> 1;

assign sine_addr = phase_now[31:22];
// AD9708/3PD9708 latches data on the rising edge of DA_CLK.
// da_data updates when sample_ce is asserted. dac_clk_i rises several clk_50m
// cycles later, giving the external DAC enough setup time.
assign da_clk    = dac_clk_i;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        phase_acc <= 32'd0;
    else if (sample_ce)
        phase_acc <= phase_acc + fixed_freq_word;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        lfsr <= 16'hace1;
    else if (sample_ce)
        lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};
end

always @(*) begin
    case (wave_sel)
        WAVE_SINE:
            raw_sample = sine_data;
        WAVE_SQUARE:
            raw_sample = sqr_sample;
        WAVE_TRIANGLE:
            raw_sample = tri_sample;
        WAVE_SAW_UP:
            raw_sample = saw_up_sample;
        WAVE_SAW_DN:
            raw_sample = saw_dn_sample;
        WAVE_DC:
            raw_sample = 8'd128;
        WAVE_NOISE:
            raw_sample = noise_sample;
        WAVE_PULSE:
            raw_sample = pulse_sample;
        default:
            raw_sample = sine_data;
    endcase
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        da_data <= 8'd128;
    else if (sample_ce && !enable)
        da_data <= center_code;
    else if (sample_ce)
        da_data <= scaled_code[7:0];
end

endmodule
