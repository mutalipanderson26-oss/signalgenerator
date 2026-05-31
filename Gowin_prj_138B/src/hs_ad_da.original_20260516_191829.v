module hs_ad_da(
    input                 sys_clk     , 
    input                 sys_rst_n   , 
    //DA port
    output                da_clk      ,  //DA driver clock supports a maximum clock frequency of 125 MHz.
    output    [7:0]       da_data     ,  
    //AD port
    input     [7:0]       ad_data     ,  
    //Input voltage out-of-range indicator
    input                 ad_otr      ,  //0: Within the measurement range 1: Beyond the measurement range
    output                ad_clk      ,  //AD driver clock, supports a maximum clock frequency of 32 MHz
    output                beep
);

//wire define 
wire      [7:0]    rd_addr;              //ROM read address
wire      [7:0]    rd_data;              //ROM data
wire               clk_50m;              //50MHz clk
wire               clk_25m;              //25MHz clk
wire               lock;                 //pll lock signal
wire               rst_n  ;              

assign   rst_n = sys_rst_n & lock ;
assign   ad_clk = clk_25m ;
assign   beep = 1'b0;

//pll
//gowin_rpll gowin_rpll(
//    .clkout     (clk_50m), 
//    .lock       (lock),     
//    .clkoutd    (clk_25m),        
//    .reset      (~sys_rst_n), 
//    .clkin      (sys_clk)           
//);

Gowin_PLL gowin_rpll(
    .clkin(sys_clk), //input  clkin
    .clkout0(clk_25m), //output  clkout0
    .clkout1(clk_50m), //output  clkout1
    .lock(lock), //output  lock
    .mdclk(sys_clk), //input  mdclk
    .reset(~sys_rst_n) //input  reset
);

//DA output
da_wave_send u_da_wave_send(
    .clk         (clk_50m), 
    .rst_n       (rst_n),
    .rd_data     (rd_data),
    .rd_addr     (rd_addr),
    .da_clk      (da_clk),  
    .da_data     (da_data)
    );

//ROM IP
Gowin_pROM u_rom_256x8b(
    .dout   (rd_data), 
    .clk    (clk_50m),
    .oce    (1'b0),
    .ce     (1'b1),
    .reset  (~rst_n), 
    .ad     (rd_addr) 
);
endmodule