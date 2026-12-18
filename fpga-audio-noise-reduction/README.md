# FPGA audio filter

Planned build · Verilog · I²S · Python

Capture microphone samples on a Basys 3, apply a four-tap moving average and compare raw and filtered audio on a PC over UART.

## First bench test

Simulate the filter before connecting the microphone. With zero initial history, an impulse of 400 followed by zeros should produce 100, 100, 100, 100, 0. Check negative inputs and allow two extra accumulator bits.

## Suggested file layout

- `rtl/`
- `testbench/`
- `constraints/`
- `python/`

[Back to portfolio](../README.md)
