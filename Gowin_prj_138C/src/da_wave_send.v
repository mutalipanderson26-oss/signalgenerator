module da_wave_send(
    input                 clk    ,  
    input                 rst_n  ,  
    
    input        [7:0]    rd_data,  //ROM data
    output  reg  [7:0]    rd_addr,  //ROM read address
    //DA port
    output                da_clk ,  
    output       [7:0]    da_data    
    );

//parameter
//Frequency adjustment
parameter  FREQ_ADJ = 8'd5;  //With a larger FREQ_ADJ value, the final output frequency will be lower, ranging from 0 to 255.

//reg define
reg    [7:0]    freq_cnt  ;  //Frequency adjustment counter

assign  da_clk = clk;       
assign  da_data = rd_data;  

always @(posedge clk or negedge rst_n) begin
    if(rst_n == 1'b0)
        freq_cnt <= 8'd0;
    else if(freq_cnt == FREQ_ADJ)    
        freq_cnt <= 8'd0;
    else         
        freq_cnt <= freq_cnt + 8'd1;
end

always @(posedge clk or negedge rst_n) begin
    if(rst_n == 1'b0)
        rd_addr <= 8'd0;
    else begin
        if(freq_cnt == FREQ_ADJ) begin
            rd_addr <= rd_addr + 8'd1;
        end    
    end            
end

endmodule