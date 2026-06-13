// Front-panel controls for the AD/DA DDS signal source.
//
// SW0 controls the sign of the DC offset. SW1..SW7 select the waveform:
//   all off: DC, SW1 sine, SW2 square, SW3 triangle, SW4 rising saw,
//   SW5 falling saw, SW6 noise, SW7 pulse.
//
// J1 rotation changes frequency by the selected step. Press J1 resets to 1 kHz.
// J2 rotation changes DC offset in DC mode, and waveform amplitude otherwise.
// Press J2 resets the value controlled by the current mode.
// Matrix keys:
//   row0 key0..key3: frequency step 100 Hz / 1 kHz / 10 kHz / 100 kHz
//   row1 key4..key7: amplitude step 0.01 V / 0.1 V / 1 V / 10 V
//   row2 key8/key9: pulse duty +10% / -10%
// The 7-segment display shows frequency step grade on digit 2 and amplitude
// step grade on digit 4, using 1..4.

module panel_control #(
    parameter integer SAMPLE_CLK_HZ = 10000000,
    parameter [19:0] BUTTON_DEBOUNCE_TICKS  = 20'd1000000,
    parameter [15:0] ENCODER_DEBOUNCE_TICKS = 16'd50000
)(
    input            clk,
    input            rst_n,

    input  [7:0]     sw,
    input  [3:0]     key_col,
    output [3:0]     key_row,
    input            enc1_a,
    input            enc1_b,
    input            enc1_sw,
    input            enc2_a,
    input            enc2_b,
    input            enc2_sw,

    output reg [3:0] wave_sel,
    output [31:0]    freq_word,
    output reg [7:0] code_min,
    output reg [7:0] code_max,
    output [15:0]    duty_u16,
    output [7:0]     seg,
    output [3:0]     dig
);

localparam [3:0] WAVE_SINE     = 4'd0;
localparam [3:0] WAVE_SQUARE   = 4'd1;
localparam [3:0] WAVE_TRIANGLE = 4'd2;
localparam [3:0] WAVE_SAW_UP   = 4'd3;
localparam [3:0] WAVE_SAW_DN   = 4'd4;
localparam [3:0] WAVE_DC       = 4'd5;
localparam [3:0] WAVE_NOISE    = 4'd6;
localparam [3:0] WAVE_PULSE    = 4'd7;

// Bring-up values for 10 MHz DAC sample clock.
// Restore these words if SAMPLE_CLK_HZ is moved back to 50 MHz later.
localparam [31:0] FREQ_WORD_MIN  = 32'd42950;      // 100 Hz @ 10 MHz
localparam [31:0] FREQ_WORD_INIT = 32'd429497;     // 1 kHz @ 10 MHz
localparam [31:0] FREQ_WORD_MAX  = 32'd429496730;  // 1 MHz @ 10 MHz bring-up
localparam [15:0] AMP_MV_MIN     = 16'd10;         // 0.01 V
localparam [15:0] AMP_MV_INIT    = 16'd1000;       // 1 V
localparam [15:0] AMP_MV_MAX     = 16'd10000;      // 10 V
localparam [15:0] DC_MV_MIN      = 16'd0;          // 0 V offset
localparam [15:0] DC_MV_INIT     = 16'd0;
localparam [15:0] DC_MV_MAX      = 16'd5000;       // +/-5 V offset by SW0 sign
localparam integer ANALOG_MIN_MV = -5000;
localparam integer ANALOG_MAX_MV = 5000;

wire        dc_mode = (sw[7:1] == 7'b0000000);
wire [15:0] key_level;
wire [15:0] key_press;
wire        enc1_cw;
wire        enc1_ccw;
wire        enc2_cw;
wire        enc2_ccw;
wire        enc1_sw_press;
wire        enc2_sw_press;

reg [31:0] freq_word_reg;
reg [15:0] amp_mv;
reg [15:0] dc_mv;
reg [3:0]  duty_index;
reg [1:0]  freq_step_index;
reg [1:0]  amp_step_index;
reg [15:0] key_level_d;

integer bias_mv_calc;
integer half_amp_mv_calc;
integer pos_headroom_mv_calc;
integer neg_headroom_mv_calc;
integer half_limit_mv_calc;
integer low_mv_calc;
integer high_mv_calc;

assign key_press = key_level & ~key_level_d;
assign freq_word = freq_word_reg;
assign duty_u16  = duty_lut(duty_index);

matrix_key_scan u_matrix_key_scan (
    .clk       (clk),
    .rst_n     (rst_n),
    .col       (key_col),
    .row       (key_row),
    .key_level (key_level)
);

debounce_button #(
    .ACTIVE_LOW(1'b1),
    .DEBOUNCE_TICKS(BUTTON_DEBOUNCE_TICKS)
) u_enc1_sw_button (
    .clk         (clk),
    .rst_n       (rst_n),
    .button_i    (enc1_sw),
    .pressed     (),
    .press_pulse (enc1_sw_press)
);

debounce_button #(
    .ACTIVE_LOW(1'b1),
    .DEBOUNCE_TICKS(BUTTON_DEBOUNCE_TICKS)
) u_enc2_sw_button (
    .clk         (clk),
    .rst_n       (rst_n),
    .button_i    (enc2_sw),
    .pressed     (),
    .press_pulse (enc2_sw_press)
);

quadrature_decoder #(
    .DEBOUNCE_TICKS(ENCODER_DEBOUNCE_TICKS)
) u_enc1_decoder (
    .clk       (clk),
    .rst_n     (rst_n),
    .enc_a     (enc1_a),
    .enc_b     (enc1_b),
    .cw_pulse  (enc1_cw),
    .ccw_pulse (enc1_ccw)
);

quadrature_decoder #(
    .DEBOUNCE_TICKS(ENCODER_DEBOUNCE_TICKS)
) u_enc2_decoder (
    .clk       (clk),
    .rst_n     (rst_n),
    .enc_a     (enc2_a),
    .enc_b     (enc2_b),
    .cw_pulse  (enc2_cw),
    .ccw_pulse (enc2_ccw)
);

sevenseg_step_display u_step_display (
    .clk             (clk),
    .rst_n           (rst_n),
    .freq_step_index (freq_step_index),
    .amp_step_index  (amp_step_index),
    .seg             (seg),
    .dig             (dig)
);

function [31:0] freq_step_word;
    input [1:0] idx;
    begin
        case (idx)
            2'd0: freq_step_word = 32'd42950;     // 100 Hz @ 10 MHz
            2'd1: freq_step_word = 32'd429497;    // 1 kHz @ 10 MHz
            2'd2: freq_step_word = 32'd4294967;   // 10 kHz @ 10 MHz
            default:
                  freq_step_word = 32'd42949673;  // 100 kHz @ 10 MHz
        endcase
    end
endfunction

function [15:0] amp_step_mv;
    input [1:0] idx;
    begin
        case (idx)
            2'd0: amp_step_mv = 16'd10;      // 0.01 V
            2'd1: amp_step_mv = 16'd100;     // 0.1 V
            2'd2: amp_step_mv = 16'd1000;    // 1 V
            default:
                  amp_step_mv = 16'd10000;   // 10 V
        endcase
    end
endfunction

function [15:0] duty_lut;
    input [3:0] idx;
    begin
        case (idx)
            4'd1: duty_lut = 16'd6554;   // 10%
            4'd2: duty_lut = 16'd13107;  // 20%
            4'd3: duty_lut = 16'd19661;  // 30%
            4'd4: duty_lut = 16'd26214;  // 40%
            4'd5: duty_lut = 16'd32768;  // 50%
            4'd6: duty_lut = 16'd39321;  // 60%
            4'd7: duty_lut = 16'd45875;  // 70%
            4'd8: duty_lut = 16'd52428;  // 80%
            4'd9: duty_lut = 16'd58982;  // 90%
            default:
                  duty_lut = 16'd32768;
        endcase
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

function [7:0] mv_to_dac_code;
    input integer mv;
    integer limited_mv;
    integer numerator_mv;
    integer code_calc;
    begin
        limited_mv   = clamp_mv(mv);
        numerator_mv = ANALOG_MAX_MV - limited_mv;
        code_calc    = (numerator_mv * 255 + 5000) / 10000;
        if (code_calc <= 0)
            mv_to_dac_code = 8'd0;
        else if (code_calc >= 255)
            mv_to_dac_code = 8'd255;
        else
            mv_to_dac_code = code_calc[7:0];
    end
endfunction

always @(*) begin
    if (sw[7])
        wave_sel = WAVE_PULSE;
    else if (sw[6])
        wave_sel = WAVE_NOISE;
    else if (sw[5])
        wave_sel = WAVE_SAW_DN;
    else if (sw[4])
        wave_sel = WAVE_SAW_UP;
    else if (sw[3])
        wave_sel = WAVE_TRIANGLE;
    else if (sw[2])
        wave_sel = WAVE_SQUARE;
    else if (sw[1])
        wave_sel = WAVE_SINE;
    else
        wave_sel = WAVE_DC;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        freq_word_reg  <= FREQ_WORD_INIT;
        amp_mv         <= AMP_MV_INIT;
        dc_mv          <= DC_MV_INIT;
        duty_index     <= 4'd5;
        freq_step_index <= 2'd1;
        amp_step_index  <= 2'd1;
        key_level_d    <= 16'd0;
    end else begin
        key_level_d <= key_level;

        if (key_press[0])
            freq_step_index <= 2'd0;
        else if (key_press[1])
            freq_step_index <= 2'd1;
        else if (key_press[2])
            freq_step_index <= 2'd2;
        else if (key_press[3])
            freq_step_index <= 2'd3;

        if (key_press[4])
            amp_step_index <= 2'd0;
        else if (key_press[5])
            amp_step_index <= 2'd1;
        else if (key_press[6])
            amp_step_index <= 2'd2;
        else if (key_press[7])
            amp_step_index <= 2'd3;

        if (key_press[8] && (duty_index < 4'd9))
            duty_index <= duty_index + 4'd1;
        else if (key_press[9] && (duty_index > 4'd1))
            duty_index <= duty_index - 4'd1;

        if (enc1_sw_press) begin
            freq_word_reg <= FREQ_WORD_INIT;
        end else if (enc1_cw) begin
            if (freq_word_reg >= FREQ_WORD_MAX - freq_step_word(freq_step_index))
                freq_word_reg <= FREQ_WORD_MAX;
            else
                freq_word_reg <= freq_word_reg + freq_step_word(freq_step_index);
        end else if (enc1_ccw) begin
            if (freq_word_reg <= FREQ_WORD_MIN + freq_step_word(freq_step_index))
                freq_word_reg <= FREQ_WORD_MIN;
            else
                freq_word_reg <= freq_word_reg - freq_step_word(freq_step_index);
        end

        if (enc2_sw_press) begin
            if (dc_mode)
                dc_mv <= DC_MV_INIT;
            else
                amp_mv <= AMP_MV_INIT;
        end else if (enc2_cw) begin
            if (dc_mode) begin
                if (amp_step_mv(amp_step_index) >= DC_MV_MAX - dc_mv)
                    dc_mv <= DC_MV_MAX;
                else
                    dc_mv <= dc_mv + amp_step_mv(amp_step_index);
            end else begin
                if (amp_mv >= AMP_MV_MAX - amp_step_mv(amp_step_index))
                    amp_mv <= AMP_MV_MAX;
                else
                    amp_mv <= amp_mv + amp_step_mv(amp_step_index);
            end
        end else if (enc2_ccw) begin
            if (dc_mode) begin
                if (amp_step_mv(amp_step_index) >= dc_mv - DC_MV_MIN)
                    dc_mv <= DC_MV_MIN;
                else
                    dc_mv <= dc_mv - amp_step_mv(amp_step_index);
            end else begin
                if (amp_mv <= AMP_MV_MIN + amp_step_mv(amp_step_index))
                    amp_mv <= AMP_MV_MIN;
                else
                    amp_mv <= amp_mv - amp_step_mv(amp_step_index);
            end
        end
    end
end

always @(*) begin
    bias_mv_calc = sw[0] ? (-1 * dc_mv) : (1 * dc_mv);
    half_amp_mv_calc = amp_mv / 2;
    pos_headroom_mv_calc = 0;
    neg_headroom_mv_calc = 0;
    half_limit_mv_calc = 0;
    low_mv_calc  = bias_mv_calc;
    high_mv_calc = bias_mv_calc;

    if (wave_sel != WAVE_DC) begin
        pos_headroom_mv_calc = ANALOG_MAX_MV - bias_mv_calc;
        neg_headroom_mv_calc = bias_mv_calc - ANALOG_MIN_MV;

        if (pos_headroom_mv_calc < 0)
            pos_headroom_mv_calc = 0;
        if (neg_headroom_mv_calc < 0)
            neg_headroom_mv_calc = 0;

        if (pos_headroom_mv_calc < neg_headroom_mv_calc)
            half_limit_mv_calc = pos_headroom_mv_calc;
        else
            half_limit_mv_calc = neg_headroom_mv_calc;

        if (half_amp_mv_calc > half_limit_mv_calc)
            half_amp_mv_calc = half_limit_mv_calc;

        low_mv_calc  = bias_mv_calc - half_amp_mv_calc;
        high_mv_calc = bias_mv_calc + half_amp_mv_calc;
    end

    code_min = mv_to_dac_code(low_mv_calc);
    code_max = mv_to_dac_code(high_mv_calc);
end

endmodule

module sevenseg_step_display(
    input            clk,
    input            rst_n,
    input      [1:0] freq_step_index,
    input      [1:0] amp_step_index,
    output reg [7:0] seg,
    output reg [3:0] dig
);

reg [15:0] scan_cnt;
wire       show_amp = scan_cnt[15];
wire [3:0] freq_grade = {2'b00, freq_step_index} + 4'd1;
wire [3:0] amp_grade  = {2'b00, amp_step_index} + 4'd1;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n)
        scan_cnt <= 16'd0;
    else
        scan_cnt <= scan_cnt + 16'd1;
end

always @(*) begin
    if (show_amp) begin
        dig = 4'b0111;          // fourth digit, active-low
        seg = bcd_to_seg(amp_grade);
    end else begin
        dig = 4'b1101;          // second digit, active-low
        seg = bcd_to_seg(freq_grade);
    end
end

function [7:0] bcd_to_seg;
    input [3:0] bcd;
    begin
        case (bcd)
            4'd1: bcd_to_seg = 8'b1111_1001;
            4'd2: bcd_to_seg = 8'b1010_0100;
            4'd3: bcd_to_seg = 8'b1011_0000;
            4'd4: bcd_to_seg = 8'b1001_1001;
            default:
                  bcd_to_seg = 8'b1111_1111;
        endcase
    end
endfunction

endmodule

module matrix_key_scan #(
    parameter [11:0] SCAN_DIV = 12'd2500,
    parameter [4:0]  DEBOUNCE_FRAMES = 5'd25
)(
    input            clk,
    input            rst_n,
    input      [3:0] col,
    output reg [3:0] row,
    output reg [15:0] key_level
);

reg [11:0] cnt;
reg        scan_tick;
reg [1:0]  scan_row;
reg [15:0] sample_frame;
reg [15:0] stable_candidate;
reg [4:0]  stable_count;

wire [3:0] col_pressed = ~col;
wire [15:0] completed_frame = {col_pressed, sample_frame[11:0]};

always @(*) begin
    case (scan_row)
        2'd0: row = 4'b1110;
        2'd1: row = 4'b1101;
        2'd2: row = 4'b1011;
        default:
              row = 4'b0111;
    endcase
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        cnt       <= 12'd0;
        scan_tick <= 1'b0;
    end else if (cnt >= SCAN_DIV - 1'b1) begin
        cnt       <= 12'd0;
        scan_tick <= 1'b1;
    end else begin
        cnt       <= cnt + 1'b1;
        scan_tick <= 1'b0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        scan_row         <= 2'd0;
        sample_frame     <= 16'd0;
        stable_candidate <= 16'd0;
        stable_count     <= 5'd0;
        key_level        <= 16'd0;
    end else if (scan_tick) begin
        case (scan_row)
            2'd0: begin
                sample_frame[3:0] <= col_pressed;
                scan_row          <= 2'd1;
            end
            2'd1: begin
                sample_frame[7:4] <= col_pressed;
                scan_row          <= 2'd2;
            end
            2'd2: begin
                sample_frame[11:8] <= col_pressed;
                scan_row           <= 2'd3;
            end
            default: begin
                sample_frame[15:12] <= col_pressed;
                scan_row            <= 2'd0;

                if (completed_frame == stable_candidate) begin
                    if (stable_count >= DEBOUNCE_FRAMES - 1'b1)
                        key_level <= completed_frame;
                    else
                        stable_count <= stable_count + 1'b1;
                end else begin
                    stable_candidate <= completed_frame;
                    stable_count     <= 5'd0;
                end
            end
        endcase
    end
end

endmodule

module debounce_button #(
    parameter        ACTIVE_LOW     = 1'b1,
    parameter [19:0] DEBOUNCE_TICKS = 20'd1000000
)(
    input  clk,
    input  rst_n,
    input  button_i,
    output pressed,
    output press_pulse
);

reg sync0;
reg sync1;
reg stable;
reg stable_d;
reg [19:0] cnt;

wire normalized = ACTIVE_LOW ? ~button_i : button_i;
wire [19:0] debounce_limit = DEBOUNCE_TICKS - 20'd1;

assign pressed     = stable;
assign press_pulse = stable & ~stable_d;

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        sync0    <= 1'b0;
        sync1    <= 1'b0;
        stable   <= 1'b0;
        stable_d <= 1'b0;
        cnt      <= 20'd0;
    end else begin
        sync0    <= normalized;
        sync1    <= sync0;
        stable_d <= stable;

        if (sync1 == stable) begin
            cnt <= 20'd0;
        end else if (cnt >= debounce_limit) begin
            stable <= sync1;
            cnt    <= 20'd0;
        end else begin
            cnt <= cnt + 20'd1;
        end
    end
end

endmodule

module quadrature_decoder #(
    parameter [15:0] DEBOUNCE_TICKS = 16'd50000
)(
    input  clk,
    input  rst_n,
    input  enc_a,
    input  enc_b,
    output reg cw_pulse,
    output reg ccw_pulse
);

reg [1:0] sync0;
reg [1:0] sync1;
reg [1:0] stable_ab;
reg [1:0] candidate_ab;
reg [15:0] cnt;

wire [15:0] debounce_limit = DEBOUNCE_TICKS - 16'd1;
wire [3:0]  transition = {stable_ab, candidate_ab};
wire        cw_transition =
    (transition == 4'b0001) ||
    (transition == 4'b0111) ||
    (transition == 4'b1110) ||
    (transition == 4'b1000);
wire        ccw_transition =
    (transition == 4'b0010) ||
    (transition == 4'b1011) ||
    (transition == 4'b1101) ||
    (transition == 4'b0100);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        sync0        <= 2'b00;
        sync1        <= 2'b00;
        stable_ab    <= 2'b00;
        candidate_ab <= 2'b00;
        cnt          <= 16'd0;
        cw_pulse     <= 1'b0;
        ccw_pulse    <= 1'b0;
    end else begin
        cw_pulse  <= 1'b0;
        ccw_pulse <= 1'b0;
        sync0     <= {enc_a, enc_b};
        sync1     <= sync0;

        if (sync1 == stable_ab) begin
            candidate_ab <= sync1;
            cnt          <= 16'd0;
        end else if (sync1 != candidate_ab) begin
            candidate_ab <= sync1;
            cnt          <= 16'd0;
        end else if (cnt >= debounce_limit) begin
            if (cw_transition)
                cw_pulse <= 1'b1;
            else if (ccw_transition)
                ccw_pulse <= 1'b1;

            stable_ab <= candidate_ab;
            cnt       <= 16'd0;
        end else begin
            cnt <= cnt + 16'd1;
        end
    end
end

endmodule
