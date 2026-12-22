package ua_test_pkg;

   import uvm_pkg::*;
   import apb_pkg::*;
   import uart_pkg::*;
   import ua_cfg_pkg::*;
   import ua_reg_pkg::*;
   import ua_env_pkg::*;
   import ua_seq_pkg::*;

   `include "uvm_macros.svh"
   `include "ua_base_test.sv"
   `include "ua_reg_test.sv"
   `include "ua_tx_test.sv"
   `include "ua_rx_test.sv"
   `include "ua_err_test.sv"
  `include "ua_edge_test.sv"
   `include "ua_rand_test.sv"
   `include "ua_demo_test.sv"

endpackage
