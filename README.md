# UART-Serial-Communication | Verilog RTL Design

A simple UART transmitter and receiver written in Verilog, with a baud rate generator and a loopback testbench. Developed and simulated in Xilinx Vivado 2022.2

Frame format: 1 start bit, 8 data bits (LSB first), 1 stop bit, no parity (8N1)
Default baud rate: 9600 at a 100 MHz system clock (both are parameters)
Receiver: 16x oversampling, start-bit validation at mid-bit, and samples at the centre of each bit
Clocking style: a single system clock with clock-enable pulses (no derived clocks)
# UART Serial Communication – Verilog Implementation

## 1. Introduction

UART (Universal Asynchronous Receiver/Transmitter) is a serial communication protocol used to transfer data between two devices. Unlike synchronous communication protocols, UART does not require a separate clock signal to be shared between the transmitter and receiver. Both sides agree on a common baud rate, which determines the speed of data transmission.

In this project, I explored the working of UART and implemented a basic UART communication system using Verilog HDL. The design includes a baud rate generator, UART transmitter, UART receiver, and a top module to connect these blocks.

I also created a testbench to understand how data moves through the design and to verify the received output.

## 2. Understanding UART Communication

UART transfers data one bit at a time. A standard UART frame consists of:

- **Start bit:** A LOW bit that indicates the beginning of transmission.
- **Data bits:** Usually 8 bits, transmitted one after another.
- **Stop bit:** A HIGH bit that indicates the end of the frame.
- **Parity bit (optional):** Used for basic error checking. It is not used in this implementation.

The UART line remains HIGH when it is idle. When transmission begins, the transmitter pulls the line LOW to indicate the start bit, followed by the data bits and then the stop bit.

### Data transmission order

UART transmits data starting from the Least Significant Bit (LSB).

For example, if the byte is `8'h41` (binary `01000001`), the transmitted data bits are:

`1 → 0 → 0 → 0 → 0 → 0 → 1 → 0`

This is important because the bits are not transmitted in the same left-to-right order in which we usually write a binary number.

## 3. Baud Rate

Baud rate represents the number of signal symbols transmitted per second. For standard UART operation, where each symbol represents one bit, it determines the bit transmission rate.

For this implementation, I used:

- System clock frequency: 100 MHz
- Baud rate: 9600
- Receiver oversampling factor: 16

The system clock period is:

\[
T_{clk}=\frac{1}{100\,MHz}=10\,ns
\]

The number of system clock cycles required for one transmitted bit is calculated as:

\[
Divisor_{TX}=\frac{Clock\ Frequency}{Baud\ Rate}
\]

\[
=\frac{100,000,000}{9600}\approx10416
\]

For the receiver, the clock enable is generated at 16 times the baud rate:

\[
Divisor_{RX}=\frac{Clock\ Frequency}{16\times Baud\ Rate}
\]

\[
=\frac{100,000,000}{16\times9600}\approx651
\]

The transmitter uses one enable pulse per bit period, while the receiver uses 16 enable pulses per bit period.

## 4. Baud Rate Generator

The baud rate generator produces two enable signals:

- `enb_tx`: Enables the transmitter to move to the next bit.
- `enb_rx`: Enables the receiver to perform its sampling operation.

Two separate counters are used to generate these signals.

The transmitter counter counts system clock cycles until it reaches the TX divisor. It then generates a one-clock-cycle enable pulse and resets the counter.

The receiver counter works similarly, but uses the RX divisor to generate an enable pulse at 16 times the baud rate.

One important point is that these enable signals are not separate clocks. The entire design still operates using the main system clock. The enable signals simply decide when the transmitter or receiver should perform its next operation.

## 5. UART Transmitter

The transmitter converts parallel data into serial data.

It accepts an 8-bit input byte and sends it one bit at a time through the TX output.

The transmitter uses a finite state machine (FSM) with four states:

| State | Function |
|---|---|
| IDLE | Waits for a request to transmit data |
| START | Sends the start bit (LOW) |
| DATA | Sends the 8 data bits, LSB first |
| STOP | Sends the stop bit (HIGH) |

### Important signals

- `data_in`: 8-bit parallel input data.
- `wr_en`: Write enable signal that requests transmission.
- `data`: Internal register used to store the input byte.
- `bitpos`: Keeps track of the data bit currently being transmitted.
- `enb`: Baud-rate enable pulse from the baud rate generator.
- `tx`: Serial output.
- `tx_busy`: Indicates whether the transmitter is currently occupied.

### Working

Initially, the transmitter stays in the IDLE state, where the TX line remains HIGH.

When `wr_en` becomes HIGH, the transmitter captures the input byte into its internal data register and moves to the START state.

When the next baud enable pulse arrives, the transmitter sends the start bit by making `tx` LOW.

After that, it enters the DATA state. On every baud enable pulse, one bit is selected using `bitpos` and sent through the TX line. The bit position increments until all 8 bits have been transmitted.

Once all data bits are sent, the transmitter moves to the STOP state. It makes the TX line HIGH and returns to IDLE.

The `tx_busy` signal remains HIGH while the transmitter is processing a frame and becomes LOW when it returns to IDLE.

## 6. UART Receiver

The receiver performs the reverse operation. It takes serial data from the RX input and reconstructs the original 8-bit parallel data.

Unlike the transmitter, the receiver needs to identify the start of a frame and sample the incoming bits at the correct time.

For this implementation, the receiver uses 16× oversampling. This means that it receives 16 enable pulses for every transmitted data bit.

The receiver uses three main states:

| State | Function |
|---|---|
| START | Detects the beginning of a frame |
| DATA | Samples the incoming data bits |
| STOP | Completes reception and updates the output |

### Important signals

- `rx`: Serial input data.
- `clken`: Receiver sampling enable from the baud rate generator.
- `sample`: Counts the oversampling pulses.
- `index`: Tracks the data bit position.
- `temp`: Temporary register used to collect the received bits.
- `data_out`: Final 8-bit received data.
- `rdy`: Indicates that valid received data is available.
- `rdy_clr`: Clears the ready flag.

### Working

The receiver initially waits for the RX line to go LOW, indicating a possible start bit.

Once the start bit is detected, the `sample` counter starts counting the receiver enable pulses. After the start-bit interval, the receiver moves to the DATA state.

In the DATA state, the receiver continues counting the 16 sampling pulses for each bit. It samples the incoming RX signal around the middle of each bit period, when the signal is expected to be stable.

Each sampled bit is stored in the temporary register at the position indicated by `index`. This process continues until all 8 bits have been received.

After receiving the data bits, the receiver moves to the STOP state. Once the stop-bit interval is completed, the received byte is transferred to `data_out` and `rdy` is asserted.

The `rdy` signal stays HIGH until `rdy_clr` is asserted, indicating that the received data has been read or acknowledged.

## 7. Top Module – Connecting the Blocks

The top module connects the baud rate generator, transmitter, and receiver.

The baud rate generator provides the enable signals to both the transmitter and receiver.

For this implementation, the transmitter output is directly connected to the receiver input through an internal signal. This is called **loopback communication**.

It allows me to test the complete transmission and reception process without requiring two separate UART devices.

The data flow is:

`Parallel Input → UART Transmitter → Serial Data → UART Receiver → Parallel Output`

## 8. Testbench and Simulation

A Verilog testbench was created to verify the UART design.

The testbench generates the system clock, applies reset, provides input data, and checks the received output.

Two test cases are used:

| Test case | Input data | Expected output |
|---|---|---|
| 1 | `8'h41` | `8'h41` |
| 2 | `8'h55` | `8'h55` |

The testbench performs the following operations:

1. Generates a 100 MHz clock.
2. Applies and releases reset.
3. Asserts `wr_en` to request transmission.
4. Waits for the transmitter to complete its operation.
5. Waits for the receiver's `rdy` signal.
6. Checks the received data against the original input.
7. Clears the ready flag before starting the next test.

The simulation helps verify the complete loopback operation and understand the relationship between the control signals, state transitions, and data transfer.

## 9. What I Learned

While working on this design, I focused on understanding how the different blocks work together rather than treating UART as just a serial data transfer module.

Some of the important things I learned are:

- How baud rate is generated using counters and clock enable pulses.
- How a finite state machine controls UART transmission and reception.
- How parallel data is converted into serial data and reconstructed at the receiver.
- Why UART transmits data starting with the LSB.
- How 16× oversampling helps the receiver sample data near the middle of each bit.
- How signals such as `wr_en`, `tx_busy`, `rdy`, and `rdy_clr` coordinate the overall operation.
- How to verify a complete RTL design using a Verilog testbench and simulation waveforms.

## 10. Tools Used

- Verilog HDL
- Xilinx Vivado 2022.2
- RTL Simulation

---

**Note:** This is a learning-oriented UART loopback implementation. It uses a 100 MHz clock, 9600 baud rate, 8-bit data, and 16× receiver oversampling. It does not currently implement parity checking or advanced error detection.
---

**Status:** RTL implementation and verification under development.
