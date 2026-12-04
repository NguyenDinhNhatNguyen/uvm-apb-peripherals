//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset, the DUT reset PRESETn is active low.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ir_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  ir_if     ir_if0(.clk(clk), .rst(rst));

  apb_intc dut0 (
    .PCLK    (clk),
    .PRESETn (!rst),
    .PADDR   (ir_if0.PADDR),
    .PSEL    (ir_if0.PSEL),
    .PENABLE (ir_if0.PENABLE),
    .PWRITE  (ir_if0.PWRITE),
    .PWDATA  (ir_if0.PWDATA),
    .PRDATA  (ir_if0.PRDATA),
    .PREADY  (ir_if0.PREADY),
    .PSLVERR (ir_if0.PSLVERR),
    .src     (ir_if0.src),
    .irq     (ir_if0.irq)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual ir_if)::set(null, "*", "IR_VIF", ir_if0);
    run_test();
  end

endmodule
