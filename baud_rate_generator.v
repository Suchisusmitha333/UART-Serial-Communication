module baud_rate_generator(
input clk,rst,
output reg tx_enb, rx_enb
    );
    
    //tx_enb,rx_enb--> enable signals for transmitter and reciever
    
    parameter clk_freq = 100000000; // system clock running at 100MHz
    parameter baud_rate=9600; 
    
    
    // transmitter sends one bit every 9600 baud interval
    // whereas - receiver samples the incoming signal 16 times within one baud interval
    
    
    
    //counters to count FPGA clock cycles 
reg [15:0]tx_counter; // counts from 0 to 10415
reg [9:0]rx_counter;  // counts from 0 to 650


// calculating how many fpga clock cycles should pass before generating an enable pulse

parameter tx_divide = clk_freq/baud_rate;  // 100000000/9600=10416.67...... one pulse approx. every 10.471 FPGA clock cycles
parameter rx_divide = clk_freq/(16 * baud_rate); // 10416/16=651.04...one pulse approx. every 651 FPGA clock cycles



//for transmitter block
always@(posedge clk) //entire block executes at every snble rising edge of 100MHz cloxk
    begin
    
        if(rst) // when reset is high
            begin
            tx_counter<=0; // clear the tx counter
            tx_enb = 0;    // make the tx enable low
            rx_enb =0;     // intention is to initialize the enables- because we dont want either modules to perform any operation while baud generator is being reset
            end  
             
             
             // if reset is low- then the following
        else if (tx_counter == tx_divide-1) //counter reaches 10415 - tx-enable becomes high
            begin
            tx_enb =1; 
            tx_counter=0;
            // one baud interval has elapsed- you may proceed with next transmission operation
            end
        else
            begin
            tx_counter<=tx_counter+1; 
            tx_enb=0;
            //req'dd baud interval hasnt elapsed-transmitter should not advance yet
            end  
            
    end


//for receiver block
always@(posedge clk)
    begin
    
        if(rst)
        begin
        rx_counter<=0;
        end
        
        else if(rx_counter == rx_divide - 1)
            begin
             rx_counter <= 0;
             rx_enb=1;            
            end
        
        
        else 
        begin 
            rx_counter<=rx_counter+1;
            rx_enb=0;
        end
        
end

assign tx_enb=(tx_counter==0)?1'b1:1'b0;
assign rx_enb=(rx_counter==0)?1'b1:1'b0;
        
endmodule
