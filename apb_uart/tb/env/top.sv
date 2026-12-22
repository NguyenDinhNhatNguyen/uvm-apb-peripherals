//***************************************************************************************************************
// Top level module: clock, reset, DUT, the VIP interfaces and the virtual interface handles in the config db.
// The APB bus is APB3: the DUT has no PSTRB or PPROT, so the APB4 checks of apb_if are off.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ua_test_pkg::*;

`include "uvm_macros.svh"

module top;

  logic clk = 0;
  logic rst_n;

  always #5 clk = ~clk;
  initial begin
    rst_n = 0;   // assigned at time 0, not in the declaration, so the asynchronous reset sees an edge
    repeat (5) @(posedge clk);
    rst_n <= 1;
  end

  wire prst_n = rst_n && !ua0.rst_req;

  apb_if  apb0 (.PCLK(clk), .PRESETn(prst_n));
  uart_if tx_if (.clk(clk));
  uart_if rx_if (.clk(clk));
  ua_if   ua0 (.clk(clk), .rst_n(prst_n));

  assign tx_if.line = ua0.tx;

  apb_uart dut0 (
    .PCLK    (clk),
    .PRESETn (prst_n),
    .PADDR   (apb0.PADDR[4:0]),
    .PSEL    (apb0.PSEL),
    .PENABLE (apb0.PENABLE),
    .PWRITE  (apb0.PWRITE),
    .PWDATA  (apb0.PWDATA),
    .PRDATA  (apb0.PRDATA),
    .PREADY  (apb0.PREADY),
    .PSLVERR (apb0.PSLVERR),
    .rx      (rx_if.line),
    .tx      (ua0.tx),
    .irq     (ua0.irq)
  );

  initial begin
    apb0.apb4 = 0;
    uvm_config_db #(virtual apb_if)::set(null, "uvm_test_top", "APB_VIF", apb0);
    uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top", "TX_VIF", tx_if);
    uvm_config_db #(virtual uart_if)::set(null, "uvm_test_top", "RX_VIF", rx_if);
    uvm_config_db #(virtual ua_if)::set(null, "*", "UA_VIF", ua0);
    run_test();
  end

endmodule
