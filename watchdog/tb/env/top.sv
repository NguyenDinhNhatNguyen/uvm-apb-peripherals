//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset, the DUT reset PRESETn is active low.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import wd_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  wdt_if     wdt_if0(.clk(clk), .rst(rst));

  apb_wdt dut0 (
    .PCLK      (clk),
    .PRESETn   (!rst),
    .PADDR     (wdt_if0.PADDR),
    .PSEL      (wdt_if0.PSEL),
    .PENABLE   (wdt_if0.PENABLE),
    .PWRITE    (wdt_if0.PWRITE),
    .PWDATA    (wdt_if0.PWDATA),
    .PRDATA    (wdt_if0.PRDATA),
    .PREADY    (wdt_if0.PREADY),
    .PSLVERR   (wdt_if0.PSLVERR),
    .wdt_reset (wdt_if0.wdt_reset)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual wdt_if)::set(null, "*", "WDT_VIF", wdt_if0);
    run_test();
  end

endmodule
