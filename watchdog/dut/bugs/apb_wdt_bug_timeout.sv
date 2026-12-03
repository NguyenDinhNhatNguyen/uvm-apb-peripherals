// Watchdog timer with an APB slave interface. See docs/spec.md.
module apb_wdt (
  input  logic        PCLK,
  input  logic        PRESETn,
  input  logic [4:0]  PADDR,
  input  logic        PSEL,
  input  logic        PENABLE,
  input  logic        PWRITE,
  input  logic [31:0] PWDATA,
  output logic [31:0] PRDATA,
  output logic        PREADY,
  output logic        PSLVERR,
  output logic        wdt_reset
);

  localparam logic [7:0] KEY = 8'hA5;

  logic        en, fired, bad_key;
  logic [15:0] timeout, count;

  wire       access = PSEL && PENABLE;
  wire [2:0] off    = PADDR[4:2];
  wire       mapped = (off <= 3'd4);
  wire       wr     = access && PWRITE && mapped;

  assign PREADY  = access;
  assign PSLVERR = access && !mapped;

  always_comb begin
    case (off)
      3'd0:    PRDATA = {31'b0, en};
      3'd1:    PRDATA = {16'b0, timeout};
      3'd2:    PRDATA = 32'b0;                  // KICK is write only
      3'd3:    PRDATA = {16'b0, count};
      3'd4:    PRDATA = {30'b0, bad_key, fired};
      default: PRDATA = 32'b0;
    endcase
  end

  wire en_rising = wr && off == 3'd0 && !en && PWDATA[0];
  wire kick      = wr && off == 3'd2;
  wire good_kick = kick && (PWDATA[7:0] == KEY);
  wire bad_kick  = kick && (PWDATA[7:0] != KEY);
  wire expire    = en && (count == 16'd0) && !good_kick;

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      en        <= 1'b0;
      timeout   <= 16'd0;
      count     <= 16'd0;
      fired     <= 1'b0;
      bad_key   <= 1'b0;
      wdt_reset <= 1'b0;
    end else begin
      if (wr && off == 3'd0) en      <= PWDATA[0];
      if (wr && off == 3'd1) timeout <= PWDATA[15:0];

      if (en_rising)            count <= timeout + 16'd1;   // BUG: one clock too long
      else if (en) begin
        if (good_kick)          count <= timeout + 16'd1;
        else if (count == 16'd0) count <= timeout + 16'd1;
        else                    count <= count - 16'd1;
      end

      wdt_reset <= expire;
      fired     <= (fired   && !(wr && off == 3'd4 && PWDATA[0])) || expire;
      bad_key   <= (bad_key && !(wr && off == 3'd4 && PWDATA[1])) || bad_kick;
    end
  end

endmodule
