//***************************************************************************************************************
// UART VIP: config, item, driver, monitor, coverage, agent, sequence.
// Frame: start bit (0), data_bits data bits LSB first, optional parity bit, stop_bits stop bits (1).
// Active: drives the line and monitors it. Passive: monitors only.
// The driver and the monitor read the cfg at the start of every frame, so a test may change it while the line is idle.
//***************************************************************************************************************
package uart_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  typedef enum {PAR_NONE, PAR_EVEN, PAR_ODD} uart_parity_e;

  `include "uart_cfg.sv"
  `include "uart_item.sv"
  `include "uart_driver.sv"
  `include "uart_monitor.sv"
  `include "uart_cov.sv"
  `include "uart_agent.sv"
  `include "uart_seq_lib.sv"

endpackage
