//***************************************************************************************************************
// APB3/APB4 VIP: master agent, slave agent (responder), monitor, coverage, sequences and a uvm_reg adapter.
// Active: the agent drives its side of the bus. Passive: monitor only (a real master or slave drives the bus).
// Usage: create an apb_cfg, set cfg.vif and cfg.is_active, put it in the config db under "cfg" for the agent.
//***************************************************************************************************************
package apb_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "apb_cfg.sv"
  `include "apb_item.sv"
  `include "apb_driver.sv"
  `include "apb_monitor.sv"
  `include "apb_cov.sv"
  `include "apb_agent.sv"
  `include "apb_seq_lib.sv"
  `include "apb_slave_driver.sv"
  `include "apb_slave_agent.sv"
  `include "apb_reg_adapter.sv"

endpackage
