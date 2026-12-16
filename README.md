# UART-Serial-Communication

A simple UART transmitter and receiver written in Verilog, with a baud rate generator and a loopback testbench. Developed and simulated in Xilinx Vivado 2022.2

Frame format: 1 start bit, 8 data bits (LSB first), 1 stop bit, no parity (8N1)
Default baud rate: 9600 at a 100 MHz system clock (both are parameters)
Receiver: 16x oversampling, start-bit validation at mid-bit, and samples at the centre of each bit
Clocking style: a single system clock with clock-enable pulses (no derived clocks)
