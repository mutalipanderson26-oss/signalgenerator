// 1024-step effective sine lookup for the DDS core.
// The table stores one quarter wave and linearly interpolates four points
// between table entries, then mirrors it into a full cycle.

module sine_lut_1024(
    input      [9:0] addr,
    output reg [7:0] data
);

wire [7:0] quarter_pos = addr[8] ? ~addr[7:0] : addr[7:0];
wire [5:0] lut_index   = quarter_pos[7:2];
wire [1:0] frac        = quarter_pos[1:0];
wire [6:0] lut_index0  = {1'b0, lut_index};
wire [6:0] lut_index1  = {1'b0, lut_index} + 7'd1;
wire [7:0] lut_data0   = sine_quarter_lut(lut_index0);
wire [7:0] lut_data1   = sine_quarter_lut(lut_index1);
wire [8:0] interp_delta = {1'b0, lut_data1} - {1'b0, lut_data0};
wire [17:0] interp_mul  = interp_delta * {16'd0, frac};
wire [9:0] positive_calc = {2'b00, lut_data0} + ((interp_mul[10:0] + 11'd2) >> 2);
wire [7:0] positive_data = positive_calc[7:0];
wire [7:0] negative_data = 8'd255 - positive_data;

always @(*) begin
    data = addr[9] ? negative_data : positive_data;
end

function [7:0] sine_quarter_lut;
    input [6:0] index;
    begin
        case (index)
        7'd0: sine_quarter_lut = 8'd128;
        7'd1: sine_quarter_lut = 8'd131;
        7'd2: sine_quarter_lut = 8'd134;
        7'd3: sine_quarter_lut = 8'd137;
        7'd4: sine_quarter_lut = 8'd140;
        7'd5: sine_quarter_lut = 8'd144;
        7'd6: sine_quarter_lut = 8'd147;
        7'd7: sine_quarter_lut = 8'd150;
        7'd8: sine_quarter_lut = 8'd153;
        7'd9: sine_quarter_lut = 8'd156;
        7'd10: sine_quarter_lut = 8'd159;
        7'd11: sine_quarter_lut = 8'd162;
        7'd12: sine_quarter_lut = 8'd165;
        7'd13: sine_quarter_lut = 8'd168;
        7'd14: sine_quarter_lut = 8'd171;
        7'd15: sine_quarter_lut = 8'd174;
        7'd16: sine_quarter_lut = 8'd177;
        7'd17: sine_quarter_lut = 8'd179;
        7'd18: sine_quarter_lut = 8'd182;
        7'd19: sine_quarter_lut = 8'd185;
        7'd20: sine_quarter_lut = 8'd188;
        7'd21: sine_quarter_lut = 8'd191;
        7'd22: sine_quarter_lut = 8'd193;
        7'd23: sine_quarter_lut = 8'd196;
        7'd24: sine_quarter_lut = 8'd199;
        7'd25: sine_quarter_lut = 8'd201;
        7'd26: sine_quarter_lut = 8'd204;
        7'd27: sine_quarter_lut = 8'd206;
        7'd28: sine_quarter_lut = 8'd209;
        7'd29: sine_quarter_lut = 8'd211;
        7'd30: sine_quarter_lut = 8'd213;
        7'd31: sine_quarter_lut = 8'd216;
        7'd32: sine_quarter_lut = 8'd218;
        7'd33: sine_quarter_lut = 8'd220;
        7'd34: sine_quarter_lut = 8'd222;
        7'd35: sine_quarter_lut = 8'd224;
        7'd36: sine_quarter_lut = 8'd226;
        7'd37: sine_quarter_lut = 8'd228;
        7'd38: sine_quarter_lut = 8'd230;
        7'd39: sine_quarter_lut = 8'd232;
        7'd40: sine_quarter_lut = 8'd234;
        7'd41: sine_quarter_lut = 8'd235;
        7'd42: sine_quarter_lut = 8'd237;
        7'd43: sine_quarter_lut = 8'd239;
        7'd44: sine_quarter_lut = 8'd240;
        7'd45: sine_quarter_lut = 8'd241;
        7'd46: sine_quarter_lut = 8'd243;
        7'd47: sine_quarter_lut = 8'd244;
        7'd48: sine_quarter_lut = 8'd245;
        7'd49: sine_quarter_lut = 8'd246;
        7'd50: sine_quarter_lut = 8'd248;
        7'd51: sine_quarter_lut = 8'd249;
        7'd52: sine_quarter_lut = 8'd250;
        7'd53: sine_quarter_lut = 8'd250;
        7'd54: sine_quarter_lut = 8'd251;
        7'd55: sine_quarter_lut = 8'd252;
        7'd56: sine_quarter_lut = 8'd253;
        7'd57: sine_quarter_lut = 8'd253;
        7'd58: sine_quarter_lut = 8'd254;
        7'd59: sine_quarter_lut = 8'd254;
        7'd60: sine_quarter_lut = 8'd254;
        7'd61: sine_quarter_lut = 8'd255;
        7'd62: sine_quarter_lut = 8'd255;
        7'd63: sine_quarter_lut = 8'd255;
        7'd64: sine_quarter_lut = 8'd255;
        default: sine_quarter_lut = 8'd255;
        endcase
    end
endfunction

endmodule
