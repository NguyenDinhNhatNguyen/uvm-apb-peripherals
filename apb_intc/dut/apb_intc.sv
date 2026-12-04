// APB interrupt controller, 8 sources, level or edge per source, fixed priority (source 0 first). See docs/spec.md.
module apb_intc (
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
  input  logic [7:0]  src,
  output logic        irq
);

  logic [7:0] mask, edge_sel, lat, prev;

  wire       access = PSEL && PENABLE;
  wire [2:0] off    = PADDR[4:2];
  wire       mapped = (off <= 3'd5);
  wire       wr     = access && PWRITE && mapped;

  wire [7:0] raw  = (edge_sel & lat) | (~edge_sel & src);
  wire [7:0] pend = raw & mask;

  logic [2:0] id;
  logic       id_valid;
  always_comb begin
    id = 3'd0; id_valid = 1'b0;
    casez (pend)
      8'b???????1: begin id = 3'd0; id_valid = 1'b1; end
      8'b??????10: begin id = 3'd1; id_valid = 1'b1; end
      8'b?????100: begin id = 3'd2; id_valid = 1'b1; end
      8'b????1000: begin id = 3'd3; id_valid = 1'b1; end
      8'b???10000: begin id = 3'd4; id_valid = 1'b1; end
      8'b??100000: begin id = 3'd5; id_valid = 1'b1; end
      8'b?1000000: begin id = 3'd6; id_valid = 1'b1; end
      8'b10000000: begin id = 3'd7; id_valid = 1'b1; end
      default: ;
    endcase
  end

  assign PREADY  = access;
  assign PSLVERR = access && !mapped;
  assign irq     = |pend;

  always_comb begin
    case (off)
      3'd0:    PRDATA = {24'b0, raw};
      3'd1:    PRDATA = {24'b0, mask};
      3'd2:    PRDATA = {24'b0, pend};
      3'd3:    PRDATA = 32'b0;                      // CLEAR is write only
      3'd4:    PRDATA = {24'b0, edge_sel};
      3'd5:    PRDATA = {28'b0, id_valid, id};
      default: PRDATA = 32'b0;
    endcase
  end

  wire [7:0] clr = (wr && off == 3'd3) ? PWDATA[7:0] : 8'h00;

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      mask <= 8'h00; edge_sel <= 8'h00; lat <= 8'h00; prev <= 8'h00;
    end else begin
      if (wr && off == 3'd1) mask     <= PWDATA[7:0];
      if (wr && off == 3'd4) edge_sel <= PWDATA[7:0];
      lat  <= (lat & ~clr) | (src & ~prev);       // a new edge wins over a clear in the same clock
      prev <= src;
    end
  end

endmodule
