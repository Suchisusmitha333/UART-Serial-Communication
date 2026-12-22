
//main motto--> take an 8'b parallel input, convert in into a serial bit stream, and transmit it through the tx output


module transmitter(input clk,wr_enb,enb,rst,input [7:0]data_in,
output reg tx,output busy
    );
    
    
    // clk--> 100MHz FPGA clock... wr_enb---> request tranmission of data... enb--> enable pulse from baud generator...
    // rst--> resets transmitter.. data in--. byte to be tranmistted
    // tx- serial transmission line.. tx_busy--> indiactes whether transmission is in progress
parameter 
    idle_state=2'b00,
    start_state=2'b01,
    data_state=2'b10,
    stop_state=2'b11;
    
    
    reg[1:0]state = idle_state;
    reg[2:0]index=3'h0;
    reg[7:0]data=8'h00;
    

    
    always@(posedge clk)
        if(rst)
        tx<=1'b1;


    
    always@(posedge clk)
    begin
    case(state)
    
    idle_state:begin
        if(wr_enb)
            begin
            state<=start_state;
            data<=data_in;
            index<=3'h0;
            end
         else
            state<=idle_state;
         end
         
      start_state:begin
         if(enb)    
            begin
            tx<=1'b0;
            state<=data_state;
            end 
         else
            state<=start_state;
         end
         
         
         data_state:begin
            if(enb)
                begin
                if(index==3'h7)
                state<=stop_state;
                else
                index<=index+3'h1;
                tx<=data[index];
                end 
             end
             
             
          stop_state:begin
            if(enb)
                begin
                tx<=1'b1;
                state<=idle_state;
                end
             end 
   
          default:begin
          tx<=1'b1;
          state<=idle_state;
          end
         
         endcase
         end
assign busy=(state !=idle_state);


endmodule
