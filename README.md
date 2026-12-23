# UART-Serial-Communication | Verilog RTL Design

A simple UART transmitter and receiver written in Verilog, with a baud rate generator and a loopback testbench. Developed and simulated in Xilinx Vivado 2022.2

Frame format: 1 start bit, 8 data bits (LSB first), 1 stop bit, no parity (8N1)
Default baud rate: 9600 at a 100 MHz system clock (both are parameters)
Receiver: 16x oversampling, start-bit validation at mid-bit, and samples at the centre of each bit
Clocking style: a single system clock with clock-enable pulses (no derived clocks)
# UART Serial Communication 

A UART (Universal Asynchronous Receiver-Transmitter) implementation using Verilog HDL, featuring serial data transmission, reception, baud-rate generation and loopback verification.

The project explores the RTL design of a fundamental serial communication protocol, from parallel-to-serial conversion to serial-to-parallel data recovery.

## Overview

UART is an asynchronous serial communication protocol widely used in embedded systems, microcontrollers and digital hardware interfaces.

This project implements a UART transmitter and receiver using a single system clock and baud-rate enable pulses.

**Design specifications**

| Parameter | Configuration |
|---|---|
| HDL | Verilog |
| Simulation / Implementation Tool | Xilinx Vivado 2022.2 |
| System Clock | 100 MHz |
| Default Baud Rate | 9600 bps |
| Data Width | 8 bits |
| Frame Format | 8N1 |
| Data Transmission | LSB first |
| RX Oversampling | 16× |
| Verification | RTL Testbench and Loopback |

## Architecture

The design consists of four primary modules:

1. **Baud Rate Generator:** Generates independent transmitter and receiver clock-enable pulses. The receiver enable operates at 16 times the configured baud rate.
2. **UART Transmitter:** Implements an FSM-based serial transmitter. It accepts an 8-bit parallel input and serializes the data into a UART frame.
3. **UART Receiver:** Samples incoming serial data and reconstructs the received byte.
4. **Top Module:** Integrates the baud-rate generator, transmitter and receiver.

## UART Frame Format

The implementation follows the standard 8N1 UART frame format:

```text
  Idle    Start       Data Bits (LSB first)       Stop
   1        0       D0 D1 D2 D3 D4 D5 D6 D7        1
```

- 1 Start bit
- 8 Data bits
- No parity bit
- 1 Stop bit

## RTL Design

The design is divided into modular Verilog files:

| File | Description |
|---|---|
| `baud_rate_generator.v` | Generates TX and RX enable pulses |
| `transmitter.v` | Implements the UART transmitter FSM |
| `receiver.v` | Implements the UART receiver logic |
| `top.v` | Integrates the transmitter, receiver and baud generator |
| `uart_top_tb.v` | Testbench for loopback simulation |

## Verification

A Verilog testbench is used to verify the UART operation through an internal loopback connection.

The transmitter output is directly connected to the receiver input.

The testbench applies parallel input bytes, initiates transmission and checks the received data.

Example test vectors:

| Test Case | Input Byte |
|---|---|
| 1 | `8'h41` |
| 2 | `8'h55` |

The simulation is intended to verify serial transmission, reception and data recovery.

## Tools Used

- Verilog HDL
- Xilinx Vivado 2022.2
- RTL Simulation
- Finite State Machines
- Digital Design and Timing Concepts

## Future Improvements

- Improve baud-rate accuracy using fractional clock division.
- Strengthen receiver start-bit and stop-bit validation.
- Add reset handling and corner-case verification.
- Verify back-to-back data transmission.
- Extend the design with configurable baud rates and data formats.
- Explore FPGA implementation and resource utilization.

## Learning Outcomes

This project provides practical experience in:

- FSM-based RTL design.
- Serial-to-parallel and parallel-to-serial conversion.
- Clock-enable generation using counters.
- UART timing and receiver oversampling.
- RTL simulation and testbench development.

---

**Status:** RTL implementation and verification under development.
