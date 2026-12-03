//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset, the DUT reset PRESETn is active low.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import tm_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  tmr_if     tmr_if0(.clk(clk), .rst(rst));

  apb_timer dut0 (
    .PCLK    (clk),
    .PRESETn (!rst),
    .PADDR   (tmr_if0.PADDR),
    .PSEL    (tmr_if0.PSEL),
    .PENABLE (tmr_if0.PENABLE),
    .PWRITE  (tmr_if0.PWRITE),
    .PWDATA  (tmr_if0.PWDATA),
    .PRDATA  (tmr_if0.PRDATA),
    .PREADY  (tmr_if0.PREADY),
    .PSLVERR (tmr_if0.PSLVERR),
    .irq     (tmr_if0.irq),
    .pwm_out (tmr_if0.pwm_out)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual tmr_if)::set(null, "*", "TMR_VIF", tmr_if0);
    run_test();
  end

endmodule
