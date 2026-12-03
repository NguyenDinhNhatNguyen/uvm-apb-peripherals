// 16 bit down counter timer with PWM and an APB slave interface. See docs/spec.md.
module apb_timer (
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
  output logic        irq,
  output logic        pwm_out
);

  logic [15:0] load, count, period, duty, pcnt;
  logic [3:0]  ctrl;
  logic        expired;

  wire       access = PSEL && PENABLE;
  wire [2:0] off    = PADDR[4:2];
  wire       mapped = (off <= 3'd5);
  wire       wr     = access && PWRITE && mapped;

  assign PREADY  = access;
  assign PSLVERR = access && !mapped;
  assign irq     = expired && ctrl[1];
  assign pwm_out = ctrl[2] && (pcnt <= duty);   // BUG: one clock too long

  always_comb begin
    case (off)
      3'd0:    PRDATA = {16'b0, load};
      3'd1:    PRDATA = {28'b0, ctrl};
      3'd2:    PRDATA = {16'b0, count};
      3'd3:    PRDATA = {31'b0, expired};
      3'd4:    PRDATA = {16'b0, period};
      3'd5:    PRDATA = {16'b0, duty};
      default: PRDATA = 32'b0;
    endcase
  end

  wire ctrl_wr   = wr && off == 3'd1;
  wire en_rising = ctrl_wr && !ctrl[0] && PWDATA[0];
  wire timeout   = ctrl[0] && (count == 16'd0);

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      load    <= 16'd0;
      ctrl    <= 4'd0;
      count   <= 16'd0;
      period  <= 16'd0;
      duty    <= 16'd0;
      pcnt    <= 16'd0;
      expired <= 1'b0;
    end else begin
      if (wr && off == 3'd0) load   <= PWDATA[15:0];
      if (wr && off == 3'd4) period <= PWDATA[15:0];
      if (wr && off == 3'd5) duty   <= PWDATA[15:0];
      if (ctrl_wr)           ctrl   <= PWDATA[3:0];

      // timer
      if (en_rising) begin
        count <= load;
      end else if (ctrl[0]) begin
        if (count != 16'd0) begin
          count <= count - 16'd1;
        end else if (ctrl[3]) begin
          if (!ctrl_wr) ctrl[0] <= 1'b0;          // one-shot: stop, unless software writes CTRL now
        end else begin
          count <= load;
        end
      end
      expired <= (expired && !(wr && off == 3'd3 && PWDATA[0])) || timeout;

      // PWM
      if (!ctrl[2])                         pcnt <= 16'd0;
      else if (pcnt + 16'd1 >= period)      pcnt <= 16'd0;
      else                                  pcnt <= pcnt + 16'd1;
    end
  end

endmodule
