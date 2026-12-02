//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset, the DUT reset PRESETn is active low.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import gp_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  gpio_if    gpio_if0(.clk(clk), .rst(rst));

  apb_gpio dut0 (
    .PCLK     (clk),
    .PRESETn  (!rst),
    .PADDR    (gpio_if0.PADDR),
    .PSEL     (gpio_if0.PSEL),
    .PENABLE  (gpio_if0.PENABLE),
    .PWRITE   (gpio_if0.PWRITE),
    .PWDATA   (gpio_if0.PWDATA),
    .PRDATA   (gpio_if0.PRDATA),
    .PREADY   (gpio_if0.PREADY),
    .PSLVERR  (gpio_if0.PSLVERR),
    .gpio_in  (gpio_if0.gpio_in),
    .gpio_out (gpio_if0.gpio_out),
    .gpio_oe  (gpio_if0.gpio_oe),
    .irq      (gpio_if0.irq)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual gpio_if)::set(null, "*", "GPIO_VIF", gpio_if0);
    run_test();
  end

endmodule
