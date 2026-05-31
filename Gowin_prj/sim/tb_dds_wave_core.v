`timescale 1ns / 1ps

// Testbench for the DDS core in src/hs_ad_da.v.
//
// How to simulate:
//   1. Add this file and src/hs_ad_da.v to the simulator.
//   2. Set tb_dds_wave_core as the simulation top.
//   3. Run long enough to cover all modes, or just run all.
//
// Outputs:
//   sim/tb_dds_wave_core.vcd : waveform file
//   sim/tb_dds_wave_core.csv : sampled data for plotting in Excel/MATLAB

module tb_dds_wave_core;

localparam integer CLK_PERIOD_NS = 20;      // 50 MHz sample clock
localparam integer SAMPLE_CLK_HZ = 50000000;
localparam integer FREQ_HZ       = 1000000; // 1 MHz, easy to see in a short sim
localparam [31:0]  FREQ_WORD     =
    ((FREQ_HZ * 64'd4294967296) + (SAMPLE_CLK_HZ / 2)) / SAMPLE_CLK_HZ;

localparam [3:0] WAVE_SINE     = 4'd0;
localparam [3:0] WAVE_SQUARE   = 4'd1;
localparam [3:0] WAVE_TRIANGLE = 4'd2;
localparam [3:0] WAVE_SAW_UP   = 4'd3;
localparam [3:0] WAVE_SAW_DN   = 4'd4;
localparam [3:0] WAVE_DC       = 4'd5;
localparam [3:0] WAVE_NOISE    = 4'd6;
localparam [3:0] WAVE_PULSE    = 4'd7;

reg         clk = 1'b0;
reg         rst_n = 1'b0;
reg  [3:0]  wave_sel = WAVE_SINE;
reg  [7:0]  sine_rom [0:255];
wire [7:0]  sine_addr;
wire [7:0]  sine_data;
wire        da_clk;
wire [7:0]  da_data;
reg signed [15:0] analog_mv;

integer i;
integer csv_fd;
integer sample_idx;

assign sine_data = sine_rom[sine_addr];

always #(CLK_PERIOD_NS / 2) clk = ~clk;

dds_wave_core dut (
    .clk              (clk),
    .rst_n            (rst_n),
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
    .code_min         (8'd140), // about -0.5 V on the board's inverted DAC chain
    .code_max         (8'd115), // about +0.5 V
    .duty_u16         (16'd32768),
    .sine_data        (sine_data),
    .sine_addr        (sine_addr),
    .da_clk           (da_clk),
    .da_data          (da_data)
);

initial begin
    // 256-point sine table, 0..255, generated with:
    // round(127.5 + 127.5 * sin(2*pi*n/256))
    sine_rom[0]=8'd128; sine_rom[1]=8'd131; sine_rom[2]=8'd134; sine_rom[3]=8'd137;
    sine_rom[4]=8'd140; sine_rom[5]=8'd143; sine_rom[6]=8'd146; sine_rom[7]=8'd149;
    sine_rom[8]=8'd152; sine_rom[9]=8'd156; sine_rom[10]=8'd159; sine_rom[11]=8'd162;
    sine_rom[12]=8'd165; sine_rom[13]=8'd168; sine_rom[14]=8'd171; sine_rom[15]=8'd174;
    sine_rom[16]=8'd177; sine_rom[17]=8'd180; sine_rom[18]=8'd183; sine_rom[19]=8'd186;
    sine_rom[20]=8'd188; sine_rom[21]=8'd191; sine_rom[22]=8'd194; sine_rom[23]=8'd197;
    sine_rom[24]=8'd199; sine_rom[25]=8'd202; sine_rom[26]=8'd205; sine_rom[27]=8'd207;
    sine_rom[28]=8'd210; sine_rom[29]=8'd212; sine_rom[30]=8'd215; sine_rom[31]=8'd217;
    sine_rom[32]=8'd219; sine_rom[33]=8'd222; sine_rom[34]=8'd224; sine_rom[35]=8'd226;
    sine_rom[36]=8'd228; sine_rom[37]=8'd230; sine_rom[38]=8'd232; sine_rom[39]=8'd234;
    sine_rom[40]=8'd236; sine_rom[41]=8'd238; sine_rom[42]=8'd240; sine_rom[43]=8'd241;
    sine_rom[44]=8'd243; sine_rom[45]=8'd245; sine_rom[46]=8'd246; sine_rom[47]=8'd248;
    sine_rom[48]=8'd249; sine_rom[49]=8'd250; sine_rom[50]=8'd251; sine_rom[51]=8'd252;
    sine_rom[52]=8'd253; sine_rom[53]=8'd254; sine_rom[54]=8'd255; sine_rom[55]=8'd255;
    sine_rom[56]=8'd255; sine_rom[57]=8'd255; sine_rom[58]=8'd255; sine_rom[59]=8'd255;
    sine_rom[60]=8'd255; sine_rom[61]=8'd255; sine_rom[62]=8'd255; sine_rom[63]=8'd255;
    sine_rom[64]=8'd255; sine_rom[65]=8'd255; sine_rom[66]=8'd255; sine_rom[67]=8'd255;
    sine_rom[68]=8'd255; sine_rom[69]=8'd254; sine_rom[70]=8'd253; sine_rom[71]=8'd252;
    sine_rom[72]=8'd251; sine_rom[73]=8'd250; sine_rom[74]=8'd249; sine_rom[75]=8'd248;
    sine_rom[76]=8'd246; sine_rom[77]=8'd245; sine_rom[78]=8'd243; sine_rom[79]=8'd241;
    sine_rom[80]=8'd240; sine_rom[81]=8'd238; sine_rom[82]=8'd236; sine_rom[83]=8'd234;
    sine_rom[84]=8'd232; sine_rom[85]=8'd230; sine_rom[86]=8'd228; sine_rom[87]=8'd226;
    sine_rom[88]=8'd224; sine_rom[89]=8'd222; sine_rom[90]=8'd219; sine_rom[91]=8'd217;
    sine_rom[92]=8'd215; sine_rom[93]=8'd212; sine_rom[94]=8'd210; sine_rom[95]=8'd207;
    sine_rom[96]=8'd205; sine_rom[97]=8'd202; sine_rom[98]=8'd199; sine_rom[99]=8'd197;
    sine_rom[100]=8'd194; sine_rom[101]=8'd191; sine_rom[102]=8'd188; sine_rom[103]=8'd186;
    sine_rom[104]=8'd183; sine_rom[105]=8'd180; sine_rom[106]=8'd177; sine_rom[107]=8'd174;
    sine_rom[108]=8'd171; sine_rom[109]=8'd168; sine_rom[110]=8'd165; sine_rom[111]=8'd162;
    sine_rom[112]=8'd159; sine_rom[113]=8'd156; sine_rom[114]=8'd152; sine_rom[115]=8'd149;
    sine_rom[116]=8'd146; sine_rom[117]=8'd143; sine_rom[118]=8'd140; sine_rom[119]=8'd137;
    sine_rom[120]=8'd134; sine_rom[121]=8'd131; sine_rom[122]=8'd128; sine_rom[123]=8'd124;
    sine_rom[124]=8'd121; sine_rom[125]=8'd118; sine_rom[126]=8'd115; sine_rom[127]=8'd112;
    sine_rom[128]=8'd109; sine_rom[129]=8'd106; sine_rom[130]=8'd103; sine_rom[131]=8'd100;
    sine_rom[132]=8'd97; sine_rom[133]=8'd94; sine_rom[134]=8'd91; sine_rom[135]=8'd88;
    sine_rom[136]=8'd85; sine_rom[137]=8'd82; sine_rom[138]=8'd79; sine_rom[139]=8'd76;
    sine_rom[140]=8'd73; sine_rom[141]=8'd70; sine_rom[142]=8'd67; sine_rom[143]=8'd65;
    sine_rom[144]=8'd62; sine_rom[145]=8'd59; sine_rom[146]=8'd57; sine_rom[147]=8'd54;
    sine_rom[148]=8'd52; sine_rom[149]=8'd49; sine_rom[150]=8'd47; sine_rom[151]=8'd44;
    sine_rom[152]=8'd42; sine_rom[153]=8'd40; sine_rom[154]=8'd37; sine_rom[155]=8'd35;
    sine_rom[156]=8'd33; sine_rom[157]=8'd31; sine_rom[158]=8'd29; sine_rom[159]=8'd27;
    sine_rom[160]=8'd25; sine_rom[161]=8'd23; sine_rom[162]=8'd21; sine_rom[163]=8'd20;
    sine_rom[164]=8'd18; sine_rom[165]=8'd16; sine_rom[166]=8'd15; sine_rom[167]=8'd13;
    sine_rom[168]=8'd12; sine_rom[169]=8'd11; sine_rom[170]=8'd10; sine_rom[171]=8'd9;
    sine_rom[172]=8'd8; sine_rom[173]=8'd7; sine_rom[174]=8'd6; sine_rom[175]=8'd5;
    sine_rom[176]=8'd4; sine_rom[177]=8'd3; sine_rom[178]=8'd2; sine_rom[179]=8'd2;
    sine_rom[180]=8'd1; sine_rom[181]=8'd1; sine_rom[182]=8'd0; sine_rom[183]=8'd0;
    sine_rom[184]=8'd0; sine_rom[185]=8'd0; sine_rom[186]=8'd0; sine_rom[187]=8'd0;
    sine_rom[188]=8'd0; sine_rom[189]=8'd0; sine_rom[190]=8'd0; sine_rom[191]=8'd0;
    sine_rom[192]=8'd0; sine_rom[193]=8'd0; sine_rom[194]=8'd0; sine_rom[195]=8'd0;
    sine_rom[196]=8'd1; sine_rom[197]=8'd1; sine_rom[198]=8'd2; sine_rom[199]=8'd2;
    sine_rom[200]=8'd3; sine_rom[201]=8'd4; sine_rom[202]=8'd5; sine_rom[203]=8'd6;
    sine_rom[204]=8'd7; sine_rom[205]=8'd8; sine_rom[206]=8'd9; sine_rom[207]=8'd10;
    sine_rom[208]=8'd11; sine_rom[209]=8'd12; sine_rom[210]=8'd13; sine_rom[211]=8'd15;
    sine_rom[212]=8'd16; sine_rom[213]=8'd18; sine_rom[214]=8'd20; sine_rom[215]=8'd21;
    sine_rom[216]=8'd23; sine_rom[217]=8'd25; sine_rom[218]=8'd27; sine_rom[219]=8'd29;
    sine_rom[220]=8'd31; sine_rom[221]=8'd33; sine_rom[222]=8'd35; sine_rom[223]=8'd37;
    sine_rom[224]=8'd40; sine_rom[225]=8'd42; sine_rom[226]=8'd44; sine_rom[227]=8'd47;
    sine_rom[228]=8'd49; sine_rom[229]=8'd52; sine_rom[230]=8'd54; sine_rom[231]=8'd57;
    sine_rom[232]=8'd59; sine_rom[233]=8'd62; sine_rom[234]=8'd65; sine_rom[235]=8'd67;
    sine_rom[236]=8'd70; sine_rom[237]=8'd73; sine_rom[238]=8'd76; sine_rom[239]=8'd79;
    sine_rom[240]=8'd82; sine_rom[241]=8'd85; sine_rom[242]=8'd88; sine_rom[243]=8'd91;
    sine_rom[244]=8'd94; sine_rom[245]=8'd97; sine_rom[246]=8'd100; sine_rom[247]=8'd103;
    sine_rom[248]=8'd106; sine_rom[249]=8'd109; sine_rom[250]=8'd112; sine_rom[251]=8'd115;
    sine_rom[252]=8'd118; sine_rom[253]=8'd121; sine_rom[254]=8'd124; sine_rom[255]=8'd127;
end

initial begin
    $dumpfile("sim/tb_dds_wave_core.vcd");
    $dumpvars(0, tb_dds_wave_core);

    csv_fd = $fopen("sim/tb_dds_wave_core.csv", "w");
    $fwrite(csv_fd, "sample,time_ns,wave_sel,sine_addr,sine_data,da_data,analog_mv\n");
    sample_idx = 0;

    repeat (5) @(posedge clk);
    rst_n = 1'b1;

    run_wave(WAVE_SINE,     80);
    run_wave(WAVE_SQUARE,   80);
    run_wave(WAVE_TRIANGLE, 80);
    run_wave(WAVE_SAW_UP,   80);
    run_wave(WAVE_SAW_DN,   80);
    run_wave(WAVE_PULSE,    80);

    $fclose(csv_fd);
    $finish;
end

always @(posedge clk) begin
    if (rst_n) begin
        $fwrite(csv_fd, "%0d,%0t,%0d,%0d,%0d,%0d,%0d\n",
            sample_idx, $time, wave_sel, sine_addr, sine_data, da_data, analog_mv);
        sample_idx = sample_idx + 1;
    end
end

always @(*) begin
    // Board analog chain from the 60K guide:
    // DAC code 0 -> about +5000 mV, DAC code 255 -> about -5000 mV.
    analog_mv = 16'sd5000 - (($signed({1'b0, da_data}) * 16'sd10000 + 16'sd127) / 16'sd255);
end

task run_wave;
    input [3:0] next_wave;
    input integer cycles;
    integer n;
    begin
        rst_n = 1'b0;
        wave_sel = next_wave;
        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        for (n = 0; n < cycles; n = n + 1)
            @(posedge clk);
    end
endtask

endmodule
