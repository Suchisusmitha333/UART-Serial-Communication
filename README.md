# UART Transmitter & Receiver in Verilog

A fully synthesizable **8-N-1 UART** (transmitter, receiver and baud-rate generator) written in Verilog HDL, verified with a self-checking loopback testbench and implemented in Xilinx Vivado 2022.2.

| | |
|---|---|
| **Language** | Verilog (IEEE 1364-2001 compatible) |
| **Clock** | 100 MHz (configurable) |
| **Baud rate** | 9600 (configurable) |
| **Frame format** | 1 start bit, 8 data bits (LSB first), no parity, 1 stop bit |
| **RX oversampling** | 16x, with mid-bit sampling |
| **Tools** | Vivado 2022.2, Icarus Verilog |

---

## Why this project

UART is one of the most widely used serial protocols in embedded systems, found in everything from microcontroller debug consoles to GPS and Bluetooth modules. It has no shared clock line, so the transmitter and receiver must agree on timing in advance. Building one from scratch means dealing with clock-domain timing, finite state machines and the problem of sampling an asynchronous signal reliably.

---

## Architecture

```
                         +--------------------------- top ----------------------------+
                         |                                                            |
 clk, rst -------------> |   +----------------------+                                 |
                         |   |  baud_rate_generator |                                 |
                         |   +----------------------+                                 |
                         |        | tx_enb (9600 Hz)   | rx_enb (16 x 9600 Hz)        |
                         |        v                    v                              |
 data_in[7:0] ---------> |   +-------------+  tx   +--------------+ ----> data_out[7:0]|
 wr_en ----------------> |   | transmitter | ----> | uart_receiver| ----> rdy          |
                         |   +-------------+       +--------------+ <---- rdy_clr      |
                         |        |                                                   |
                         |        +--> busy                                           |
                         +------------------------------------------------------------+
                              (tx is looped back internally to rx for self-test)
```

### Modules

| Module | Role |
|---|---|
| `baud_rate_generator` | Divides the system clock into two **single-cycle enable pulses**: `tx_enb` at the baud rate and `rx_enb` at 16x the baud rate. |
| `transmitter` | 4-state FSM (`IDLE → START → DATA → STOP`). Latches the input byte and shifts it out LSB-first, one bit per baud tick. Raises `busy` while a frame is in progress. |
| `uart_receiver` | 4-state FSM (`IDLE → START → DATA → STOP`) clocked by the 16x tick. Detects the falling edge of the start bit, re-checks it at its midpoint to reject glitches, samples each data bit at its centre, validates the stop bit, then raises `rdy`. |
| `top` | Connects the three blocks in a loopback configuration (TX output feeds RX input). |

### Design decisions

- **Clock enables instead of derived clocks.** The baud generator makes one-cycle enable pulses, and all flip-flops run on the single system clock. This avoids clock-domain-crossing problems and fits FPGA clocking resources properly.
- **Parameterized timing.** `CLK_FREQ` and `BAUD_RATE` are module parameters. Divider values and counter widths are computed with `$clog2`, so changing the baud rate is a one-line change.
- **Write request captured on the system clock.** A one-cycle `wr_en` pulse is never missed, even though the baud tick is thousands of cycles apart.
- **Line changes only on baud ticks.** Every bit, including the start bit, lasts exactly one baud period (see *Bug found during verification* below).
- **Synchronous reset** on every register.
- **Stop-bit validation.** The receiver only publishes a byte when the stop bit is high, so a framing error is not passed on as valid data.

---

## Frame format and timing

```
 idle   start   D0   D1   D2   D3   D4   D5   D6   D7   stop   idle
 ‾‾‾‾‾‾\______/‾‾‾‾\____/ ...                          /‾‾‾‾‾‾‾‾‾‾‾‾
```

Example: `8'h41` (ASCII `A` = `01000001`) goes out LSB-first as `1 0 0 0 0 0 1 0`.

| Parameter | Value |
|---|---|
| Bit period | 1 / 9600 = 104.17 µs |
| Frame length | 10 bits = 1.04 ms |
| TX divider | 100 MHz / 9600 = **10416** clocks |
| RX divider | 100 MHz / (16 × 9600) = **651** clocks (16 × 651 = 10416, so RX and TX tick rates match exactly) |
| Actual baud rate | 9600.6 baud (0.006 % error from integer division) |

The receiver counts 8 ticks after the falling edge to reach the **middle of the start bit**, then 16 ticks per bit to land in the **middle of every following bit**. That gives it about half a bit period of tolerance for clock mismatch and noise.

---

## Interface

### `top`

| Port | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | System clock (100 MHz default) |
| `rst` | in | 1 | Synchronous reset, active high |
| `data_in` | in | 8 | Byte to transmit |
| `wr_en` | in | 1 | Pulse for one clock to start transmitting `data_in` |
| `busy` | out | 1 | High while a frame is being transmitted |
| `rdy` | out | 1 | High when a received byte is available |
| `rdy_clr` | in | 1 | Pulse to clear `rdy` |
| `data_out` | out | 8 | Last received byte |

---

## Running the simulation

### Icarus Verilog

```bash
iverilog -g2012 -o uart_sim uart.v
vvp uart_sim
```

### Vivado

1. Add `uart.v` as a design and simulation source, with `uart_top_tb` as the simulation top.
2. Run **Behavioral Simulation** and click **Run All**. A full frame takes about 1.04 ms, so the default 1 µs run length is not enough.
3. For post-implementation timing simulation, wait about 200 ns before the first reset pulse so the Xilinx global set/reset (GSR) has released.

### Expected output

```
PASS: received 41 at time 1100285000
PASS: received 55 at time 2141885000
PASS: received 00 at time 3183485000
PASS: received ff at time 4225085000
All UART loopback tests passed.
```

(Times are in ps.)

---

## Verification

The testbench (`uart_top_tb`) is self-checking: it sends a byte, waits for `rdy`, compares `data_out` with the expected value and stops with a `FAIL` message on any mismatch.

| Test | Purpose |
|---|---|
| `0x41` | ASCII 'A', a typical byte |
| `0x55` | `01010101`, the maximum number of transitions |
| `0x00` | All zeros, with a long run of low bits after the start bit |
| `0xFF` | All ones, where an error would merge into the idle line |

I also ran a separate stress test: **48 bytes, each started at a different phase relative to the baud tick**, with 0 mismatches. Earlier runs of the same stress test are what exposed the bug below.

### Bug found during verification

The first version drove the line low as soon as `wr_en` arrived. The baud tick is not aligned with `wr_en`, so if the request landed late in a baud period, the **start bit came out shorter than one bit time**. In those cases the receiver's midpoint check saw data instead of the start bit, and the byte was corrupted. The fixed-input testbench never caught it, because it always wrote at the same phase.

The fix: the transmitter now latches the data immediately but waits for the next baud tick before driving the start bit. After the change the phase sweep gave 0 mismatches, where 6 of 24 bytes failed before.

---

## Repository structure

```
.
├── README.md
├── src/
│   └── uart.v          # baud generator, transmitter, receiver, top
├── tb/
│   └── uart_top_tb.v   # self-checking loopback testbench
└── docs/
    └── waveform.png    # simulation screenshot
```

(`uart.v` currently contains the testbench as well. Splitting it is optional.)

---

## Limitations and future work

- Only 8-N-1 is supported. Parity and 2 stop bits could be added.
- The receiver does not synchronize `rx` with a two-flip-flop chain. That's not needed in loopback, but **it is needed for a real external pin** to avoid metastability.
- There are no framing-error or overrun status flags. A bad stop bit is silently discarded.
- There are no TX/RX FIFOs, so software must read each byte before the next one arrives.
- Next steps: test on an FPGA board against a PC serial terminal, add an AXI-Lite or UART-Lite style register interface, and add parity and a configurable data width.

---

## What I learned

- Designing finite state machines for timing-critical serial protocols
- Why oversampling and mid-bit sampling make asynchronous reception reliable
- Using clock enables instead of derived clocks
- Writing self-checking testbenches, and why testing only one input phase is not enough
- Reading and debugging waveforms in Vivado, including the behavior of post-implementation simulation

---

## Author

**Your Name** – [GitHub](https://github.com/your-username) · [LinkedIn](https://linkedin.com/in/your-profile)
