//***************************************************************************************************************
// Interface of apb_pwm with the assertions for rules P1 and P2 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface pw_if (input logic clk, input logic rst);

  // APB and sources, driven by the testbench
  logic [4:0]  PADDR;
  logic        PSEL;
  logic        PENABLE;
  logic        PWRITE;
  logic [31:0] PWDATA;
  // driven by the DUT
  wire  [31:0] PRDATA;
  wire         PREADY;
  wire         PSLVERR;
  wire  [3:0]  pwm;

  initial begin
    PADDR   = 0;
    PSEL    = 0;
    PENABLE = 0;
    PWRITE  = 0;
    PWDATA  = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  wire access   = PSEL && PENABLE;
  wire unmapped = access && (PADDR[4:2] > 3'd5);

  A_PREADY_ACCESS: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PREADY))
    PREADY == access)
    else $error("A_PREADY_ACCESS: PREADY is not equal to PSEL && PENABLE");

  A_SLVERR_UNMAPPED: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSLVERR))
    unmapped |-> PSLVERR)
    else $error("A_SLVERR_UNMAPPED: no PSLVERR on an unmapped access");

  A_NO_SLVERR_MAPPED: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSLVERR))
    PSLVERR |-> unmapped)
    else $error("A_NO_SLVERR_MAPPED: PSLVERR on a mapped access or outside the access phase");

  A_PWM_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    !$isunknown(pwm))
    else $error("A_PWM_KNOWN: pwm is X or Z");

  C_PWM_RISE: cover property (@(posedge clk) $rose(pwm[0]));

endinterface
