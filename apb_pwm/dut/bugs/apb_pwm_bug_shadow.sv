// BUG VARIANT 2. APB PWM, 4 channels, shared period, per channel duty and polarity, shadowed registers. See docs/spec.md.
module apb_pwm (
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
  output logic [3:0]  pwm
);

  logic [4:0]  ctrl;                 // [0] enable, [4:1] polarity of channel 0 to 3
  logic [15:0] per_s, per_a, cnt;    // _s: register (shadow), _a: active value
  logic [15:0] duty_s [4], duty_a [4];

  wire       access = PSEL && PENABLE;
  wire [2:0] off    = PADDR[4:2];
  wire       mapped = (off <= 3'd5);
  wire       wr     = access && PWRITE && mapped;

  assign PREADY  = access;
  assign PSLVERR = access && !mapped;

  always_comb begin
    case (off)
      3'd0:    PRDATA = {27'b0, ctrl};
      3'd1:    PRDATA = {16'b0, per_s};
      3'd2:    PRDATA = {16'b0, duty_s[0]};
      3'd3:    PRDATA = {16'b0, duty_s[1]};
      3'd4:    PRDATA = {16'b0, duty_s[2]};
      3'd5:    PRDATA = {16'b0, duty_s[3]};
      default: PRDATA = 32'b0;
    endcase
  end

  always_comb
    for (int i = 0; i < 4; i++)
      pwm[i] = (ctrl[0] && (cnt < duty_a[i])) ^ ctrl[1 + i];

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      ctrl <= 5'h00; per_s <= 16'h0; per_a <= 16'h0; cnt <= 16'h0;
      for (int i = 0; i < 4; i++) begin duty_s[i] <= 16'h0; duty_a[i] <= 16'h0; end
    end else begin
      if (wr) begin
        case (off)
          3'd0: ctrl <= PWDATA[4:0];
          3'd1: per_s <= PWDATA[15:0];
          3'd2: begin duty_s[0] <= PWDATA[15:0]; duty_a[0] <= PWDATA[15:0]; end   // BUG: acts at once
          3'd3: begin duty_s[1] <= PWDATA[15:0]; duty_a[1] <= PWDATA[15:0]; end
          3'd4: begin duty_s[2] <= PWDATA[15:0]; duty_a[2] <= PWDATA[15:0]; end
          3'd5: begin duty_s[3] <= PWDATA[15:0]; duty_a[3] <= PWDATA[15:0]; end
          default: ;
        endcase
      end
      // disabled: the counter is held at 0 and the active values follow the registers.
      // enabled: the active values are loaded when the counter reaches the active period.
      if (!ctrl[0] || cnt == per_a) begin
        cnt <= 16'h0;
        per_a <= per_s;
        for (int i = 0; i < 4; i++) duty_a[i] <= duty_s[i];
      end else cnt <= cnt + 16'h1;
    end
  end

endmodule
