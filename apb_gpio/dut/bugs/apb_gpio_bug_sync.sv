// 8 bit GPIO with an APB slave interface. See docs/spec.md.
module apb_gpio (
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
  input  logic [7:0]  gpio_in,
  output logic [7:0]  gpio_out,
  output logic [7:0]  gpio_oe,
  output logic        irq
);

  logic [7:0] data_out, dir, int_en, status;
  logic [7:0] s1, s2, d;                 // synchronizer and edge detect

  wire       access = PSEL && PENABLE;
  wire [2:0] off    = PADDR[4:2];
  wire       mapped = (off <= 3'd4);
  wire       wr     = access && PWRITE && mapped;

  assign PREADY   = access;
  assign PSLVERR  = access && !mapped;
  assign gpio_out = data_out;
  assign gpio_oe  = dir;
  assign irq      = |status;

  always_comb begin
    case (off)
      3'd0:    PRDATA = {24'b0, data_out};
      3'd1:    PRDATA = {24'b0, dir};
      3'd2:    PRDATA = {24'b0, s1};   // BUG: one synchronizer flip-flop
      3'd3:    PRDATA = {24'b0, int_en};
      3'd4:    PRDATA = {24'b0, status};
      default: PRDATA = 32'b0;
    endcase
  end

  wire [7:0] rise = s2 & ~d;
  wire [7:0] set  = rise & int_en;
  wire [7:0] clr  = (wr && off == 3'd4) ? PWDATA[7:0] : 8'h00;

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      data_out <= 8'h00;
      dir      <= 8'h00;
      int_en   <= 8'h00;
      status   <= 8'h00;
      s1       <= 8'h00;
      s2       <= 8'h00;
      d        <= 8'h00;
    end else begin
      s1 <= gpio_in;
      s2 <= s1;
      d  <= s2;
      if (wr && off == 3'd0) data_out <= PWDATA[7:0];
      if (wr && off == 3'd1) dir      <= PWDATA[7:0];
      if (wr && off == 3'd3) int_en   <= PWDATA[7:0];
      status <= (status & ~clr) | set;   // a new edge wins over a clear
    end
  end

endmodule
