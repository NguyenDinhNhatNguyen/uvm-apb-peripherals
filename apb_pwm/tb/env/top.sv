//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset, the DUT reset PRESETn is active low.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import pw_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  pw_if     pw_if0(.clk(clk), .rst(rst));

  apb_pwm dut0 (
    .PCLK    (clk),
    .PRESETn (!rst),
    .PADDR   (pw_if0.PADDR),
    .PSEL    (pw_if0.PSEL),
    .PENABLE (pw_if0.PENABLE),
    .PWRITE  (pw_if0.PWRITE),
    .PWDATA  (pw_if0.PWDATA),
    .PRDATA  (pw_if0.PRDATA),
    .PREADY  (pw_if0.PREADY),
    .PSLVERR (pw_if0.PSLVERR),
    .pwm     (pw_if0.pwm)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual pw_if)::set(null, "*", "PW_VIF", pw_if0);
    run_test();
  end

endmodule
