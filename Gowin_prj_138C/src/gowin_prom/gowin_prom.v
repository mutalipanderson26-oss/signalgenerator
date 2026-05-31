//Copyright (C)2014-2025 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: IP file
//Tool Version: V1.9.11.02 (64-bit)
//Part Number: GW5AT-LV60PG484AC1/I0
//Device: GW5AT-60
//Device Version: B
//Created Time: Mon Sep 22 16:32:55 2025

module Gowin_pROM (dout, clk, oce, ce, reset, ad);

output [7:0] dout;
input clk;
input oce;
input ce;
input reset;
input [7:0] ad;

wire [23:0] prom_inst_0_dout_w;
wire gw_gnd;

assign gw_gnd = 1'b0;

pROM prom_inst_0 (
    .DO({prom_inst_0_dout_w[23:0],dout[7:0]}),
    .CLK(clk),
    .OCE(oce),
    .CE(ce),
    .RESET(reset),
    .AD({gw_gnd,gw_gnd,gw_gnd,ad[7:0],gw_gnd,gw_gnd,gw_gnd})
);

defparam prom_inst_0.READ_MODE = 1'b0;
defparam prom_inst_0.BIT_WIDTH = 8;
defparam prom_inst_0.RESET_MODE = "SYNC";
defparam prom_inst_0.INIT_RAM_00 = 256'hD6D4D1CFCDCAC8C5C2C0BDBAB8B5B2AFACA9A6A3A09D9A9794918E8B8885827F;
defparam prom_inst_0.INIT_RAM_01 = 256'hFDFDFDFDFDFCFCFBFAFAF9F8F7F6F5F4F3F1F0EFEDEBEAE8E6E5E3E1DFDDDAD8;
defparam prom_inst_0.INIT_RAM_02 = 256'hDADDDFE1E3E5E6E8EAEBEDEFF0F1F3F4F5F6F7F8F9FAFAFBFCFCFDFDFDFDFDFE;
defparam prom_inst_0.INIT_RAM_03 = 256'h8285888B8E9194979A9DA0A3A6A9ACAFB2B5B8BABDC0C2C5C8CACDCFD1D4D6D8;
defparam prom_inst_0.INIT_RAM_04 = 256'h27292C2E303335383B3D404345484B4E5154575A5D606366696C6F7275787B7F;
defparam prom_inst_0.INIT_RAM_05 = 256'h000000000001010203030405060708090A0C0D0E1012131517181A1C1E202325;
defparam prom_inst_0.INIT_RAM_06 = 256'h23201E1C1A1817151312100E0D0C0A0908070605040303020101000000000000;
defparam prom_inst_0.INIT_RAM_07 = 256'h7B7875726F6C696663605D5A5754514E4B484543403D3B383533302E2C292725;

endmodule //Gowin_pROM
