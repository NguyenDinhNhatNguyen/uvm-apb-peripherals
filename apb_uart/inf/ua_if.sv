//***************************************************************************************************************
// Side signals of apb_uart that are not on the APB bus or a UART line: the interrupt, plus checks on both lines.
//***************************************************************************************************************
`timescale 1ns/1ps

interface ua_if (input logic clk, input logic rst_n);

  logic irq;
  logic tx;
  logic rst_req = 0;   // the test asks for a reset, top combines it with the power-on reset

  task do_reset(int unsigned n);
    @(negedge clk) rst_req = 1;
    repeat (n) @(negedge clk);
    rst_req = 0;
  endtask

  A_NO_X: assert property (@(posedge clk) disable iff (!rst_n) !$isunknown({irq, tx}))
    else $error("A_NO_X: X on irq or tx");

  // R12: tx is high while the reset is applied
  A_TX_RESET: assert property (@(posedge clk) !rst_n |-> tx === 1'b1)
    else $error("A_TX_RESET: tx not high during reset");

  C_IRQ: cover property (@(posedge clk) disable iff (!rst_n) $rose(irq));

endinterface
