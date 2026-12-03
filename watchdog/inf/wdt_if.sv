//***************************************************************************************************************
// Interface of apb_wdt with the assertions for rule D8 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface wdt_if (input logic clk, input logic rst);

  // APB, driven by the testbench
  logic [4:0]  PADDR;
  logic        PSEL;
  logic        PENABLE;
  logic        PWRITE;
  logic [31:0] PWDATA;
  // APB, driven by the DUT
  wire  [31:0] PRDATA;
  wire         PREADY;
  wire         PSLVERR;
  // output
  wire         wdt_reset;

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
  wire unmapped = access && (PADDR[4:2] > 3'd4);

  A_PREADY_ACCESS: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PREADY))
    PREADY == access)
    else $error("A_PREADY_ACCESS: PREADY is not equal to PSEL && PENABLE");

  A_SLVERR_UNMAPPED: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSLVERR))
    unmapped |-> PSLVERR)
    else $error("A_SLVERR_UNMAPPED: no PSLVERR on an unmapped access");

  A_NO_SLVERR_MAPPED: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSLVERR))
    PSLVERR |-> unmapped)
    else $error("A_NO_SLVERR_MAPPED: PSLVERR on a mapped access or outside the access phase");

  A_OUTPUT_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    !$isunknown(wdt_reset))
    else $error("A_OUTPUT_KNOWN: wdt_reset is X or Z");

  // D3: wdt_reset is a one clock pulse
  A_RESET_PULSE: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(wdt_reset))
    wdt_reset |=> !wdt_reset)
    else $error("A_RESET_PULSE: wdt_reset is high for more than one clock");

  C_RESET: cover property (@(posedge clk) $rose(wdt_reset));

endinterface
