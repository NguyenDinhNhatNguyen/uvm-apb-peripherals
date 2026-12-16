//***************************************************************************************************************
// APB3/APB4 interface (AMBA APB Protocol Specification, ARM IHI 0024C). APB4 adds PSTRB and PPROT.
// Set apb4 = 0 for an APB3 bus where nobody drives PSTRB and PPROT, so their checks are off.
// Address and data are 32 bits. A DUT with a narrower PADDR connects the low bits.
// Master signals are driven by apb_master_driver when the agent is active, or by the real master when passive.
// The assertions check the master and slave timing rules of the spec, so they also work in passive mode.
//***************************************************************************************************************
`timescale 1ns/1ps

interface apb_if (input logic PCLK, input logic PRESETn);

  logic [31:0] PADDR;
  logic        PSEL;
  logic        PENABLE;
  logic        PWRITE;
  logic [31:0] PWDATA;
  logic [3:0]  PSTRB;
  logic [2:0]  PPROT;
  logic [31:0] PRDATA;
  logic        PREADY;
  logic        PSLVERR;

  bit checks_on = 1;  // the test can turn the protocol assertions off
  bit apb4      = 1;  // PSTRB and PPROT are driven

  wire setup  = PSEL && !PENABLE;
  wire access = PSEL &&  PENABLE;

  // a transfer always goes from SETUP to ACCESS in the next clock
  A_SETUP_TO_ACCESS: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on)
    setup |=> access)
    else $error("A_SETUP_TO_ACCESS: PENABLE not set in the clock after the setup phase");

  // PENABLE is only high inside a selected transfer
  A_PENABLE_NEEDS_PSEL: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on)
    PENABLE |-> PSEL)
    else $error("A_PENABLE_NEEDS_PSEL: PENABLE high while PSEL low");

  // address, direction and write data do not change from SETUP until the transfer completes
  A_STABLE_SETUP: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on)
    setup |=> $stable(PADDR) && $stable(PWRITE) && (!PWRITE || $stable(PWDATA)) && (!apb4 || $stable({PSTRB, PPROT})))
    else $error("A_STABLE_SETUP: PADDR, PWRITE or PWDATA changed between setup and access");

  A_STABLE_WAIT: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on)
    access && !PREADY |=> access && $stable(PADDR) && $stable(PWRITE) && (!PWRITE || $stable(PWDATA)) && (!apb4 || $stable({PSTRB, PPROT})))
    else $error("A_STABLE_WAIT: master changed the transfer during a wait state");

  // APB4: write strobes are not active in a read transfer
  A_STRB_READ: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on || !apb4)
    PSEL && !PWRITE |-> PSTRB == 4'h0)
    else $error("A_STRB_READ: PSTRB not 0 in a read transfer");

  // PENABLE goes low after the last clock of the transfer; a back-to-back transfer starts with a new SETUP
  A_PENABLE_LOW_AFTER: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on)
    access && PREADY |=> !PENABLE)
    else $error("A_PENABLE_LOW_AFTER: PENABLE still high after a completed transfer");

  // no X on control while selected, and no X on the response when the transfer completes
  A_NO_X_CTRL: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on)
    PSEL |-> !$isunknown({PADDR, PWRITE, PENABLE}) && (!apb4 || !$isunknown({PSTRB, PPROT})))
    else $error("A_NO_X_CTRL: X or Z on PADDR, PWRITE or PENABLE while PSEL");

  A_NO_X_RESP: assert property (@(posedge PCLK) disable iff (!PRESETn || !checks_on)
    access |-> !$isunknown(PREADY) && (!PREADY || !$isunknown(PSLVERR)) && (!PREADY || PWRITE || !$isunknown(PRDATA)))
    else $error("A_NO_X_RESP: X or Z on PREADY, PSLVERR or read PRDATA");

  C_WAIT_STATE: cover property (@(posedge PCLK) access && !PREADY);
  C_SLVERR:     cover property (@(posedge PCLK) access && PREADY && PSLVERR);
  C_BACK2BACK:  cover property (@(posedge PCLK) access && PREADY ##1 setup);
  C_PART_STRB:  cover property (@(posedge PCLK) setup && PWRITE && PSTRB != 4'hF);

endinterface
