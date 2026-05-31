// Front-panel controls for the AD/DA DDS signal source.
//
// BUT0..BUT7 select waveforms:
//   0 sine, 1 square, 2 triangle, 3 saw up, 4 saw down, 5 dc, 6 noise, 7 pulse
//
// J1 rotary encoder changes frequency. Pressing J1 increases pulse duty by 10%.
// J2 rotary encoder changes amplitude. Pressing J2 decreases pulse duty by 10%.

module panel_control #(
    parameter [19:0] BUTTON_DEBOUNCE_TICKS  = 20'd1000000,
    parameter [15:0] ENCODER_DEBOUNCE_TICKS = 16'd50000
)(
    input            clk,
    input            rst_n,

    input  [7:0]     but,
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
    output [15:0]    duty_u16
);

wire [7:0] but_press;
wire       enc1_cw;
wire       enc1_ccw;
wire       enc2_cw;
wire       enc2_ccw;
wire       enc1_sw_press;
wire       enc2_sw_press;

reg [3:0] freq_index;
reg [2:0] amp_index;
reg [3:0] duty_index;

genvar gi;
generate
    for (gi = 0; gi < 8; gi = gi + 1) begin : gen_but_debounce
        debounce_button #(
            .ACTIVE_LOW(1'b1),
            .DEBOUNCE_TICKS(BUTTON_DEBOUNCE_TICKS)
        ) u_button (
            .clk         (clk),
            .rst_n       (rst_n),
            .button_i    (but[gi]),
            .pressed     (),
            .press_pulse (but_press[gi])
        );
    end
endgenerate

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

function [31:0] freq_word_lut;
    input [3:0] idx;
    begin
        case (idx)
            4'd0:  freq_word_lut = 32'd8590;       // 100 Hz
            4'd1:  freq_word_lut = 32'd17180;      // 200 Hz
            4'd2:  freq_word_lut = 32'd42950;      // 500 Hz
            4'd3:  freq_word_lut = 32'd85899;      // 1 kHz
            4'd4:  freq_word_lut = 32'd171799;     // 2 kHz
            4'd5:  freq_word_lut = 32'd429497;     // 5 kHz
            4'd6:  freq_word_lut = 32'd858993;     // 10 kHz
            4'd7:  freq_word_lut = 32'd1717987;    // 20 kHz
            4'd8:  freq_word_lut = 32'd4294967;    // 50 kHz
            4'd9:  freq_word_lut = 32'd8589935;    // 100 kHz
            4'd10: freq_word_lut = 32'd17179869;   // 200 kHz
            4'd11: freq_word_lut = 32'd42949673;   // 500 kHz
            4'd12: freq_word_lut = 32'd85899346;   // 1 MHz
            4'd13: freq_word_lut = 32'd171798692;  // 2 MHz
            4'd14: freq_word_lut = 32'd429496730;  // 5 MHz
            default:
                   freq_word_lut = 32'd858993459;  // 10 MHz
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

assign freq_word = freq_word_lut(freq_index);
assign duty_u16  = duty_lut(duty_index);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        wave_sel   <= 4'd0;
        freq_index <= 4'd3;
        amp_index  <= 3'd2;
        duty_index <= 4'd5;
    end else begin
        if (but_press[0])
            wave_sel <= 4'd0;
        else if (but_press[1])
            wave_sel <= 4'd1;
        else if (but_press[2])
            wave_sel <= 4'd2;
        else if (but_press[3])
            wave_sel <= 4'd3;
        else if (but_press[4])
            wave_sel <= 4'd4;
        else if (but_press[5])
            wave_sel <= 4'd5;
        else if (but_press[6])
            wave_sel <= 4'd6;
        else if (but_press[7])
            wave_sel <= 4'd7;

        if (enc1_cw && (freq_index < 4'd15))
            freq_index <= freq_index + 4'd1;
        else if (enc1_ccw && (freq_index > 4'd0))
            freq_index <= freq_index - 4'd1;

        if (enc2_cw && (amp_index < 3'd7))
            amp_index <= amp_index + 3'd1;
        else if (enc2_ccw && (amp_index > 3'd0))
            amp_index <= amp_index - 3'd1;

        if (enc1_sw_press && (duty_index < 4'd9))
            duty_index <= duty_index + 4'd1;
        else if (enc2_sw_press && (duty_index > 4'd1))
            duty_index <= duty_index - 4'd1;
    end
end

always @(*) begin
    case (amp_index)
        3'd0: begin code_min = 8'd131; code_max = 8'd126; end // about 0.2 Vpp
        3'd1: begin code_min = 8'd135; code_max = 8'd122; end // about 0.5 Vpp
        3'd2: begin code_min = 8'd141; code_max = 8'd115; end // about 1.0 Vpp
        3'd3: begin code_min = 8'd154; code_max = 8'd103; end // about 2.0 Vpp
        3'd4: begin code_min = 8'd166; code_max = 8'd90;  end // about 3.0 Vpp
        3'd5: begin code_min = 8'd192; code_max = 8'd64;  end // about 5.0 Vpp
        3'd6: begin code_min = 8'd230; code_max = 8'd26;  end // about 8.0 Vpp
        default:
              begin code_min = 8'd255; code_max = 8'd0;   end // about 10 Vpp
    endcase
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
