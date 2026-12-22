
module top(

input rst, input [7:0] data_in, input wr_en, input clk, rdy_clr, output rdy, busy, output [7:0] data_out

    );
    
    wire tx_clk_en,rx_clk_en;
    wire tx_temp;    
    
    baud_rate_generator brg( clk, rst, tx_clk_en, rx_clk_en);
    
    transmitter tr_uart(clk, wr_enb, tx_clk_en, rst, data_in, tx_temp, busy);
    
    uart_receiver rx_uart( clk,rst,tx_temp,rdy_clr, rx_clk_en, rdy, data_out);
    
 
endmodule


