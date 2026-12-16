//***************************************************************************************************************
// One UART serial line. Use one interface per direction:
//   agent -> DUT RX : active uart_agent drives `line`, its monitor watches the same line
//   DUT TX -> agent : passive uart_agent, connect the DUT TX output to `line`
// Bit time is counted in clocks of `clk` (cfg.clks_per_bit).
//***************************************************************************************************************
`timescale 1ns/1ps

interface uart_if (input logic clk);
  logic line;   // single driver: the uart_driver (active) or a continuous assign from the DUT (passive)
endinterface
