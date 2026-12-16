// UART with an APB3 slave interface, 8-deep TX and RX FIFOs. See docs/spec.md.
module apb_uart (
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
  input  logic        rx,
  output logic        tx,
  output logic        irq
);

  localparam bit [2:0] DATA = 0, STATUS = 1, CTRL = 2, BAUD = 3, IER = 4, ISR = 5;

  logic [6:0]  ctrl;
  logic [15:0] baud;
  logic [5:0]  ier;
  logic [5:2]  sticky;          // ISR[5:2]: parity_err, frame_err, rx_overrun, tx_ovf

  wire       access = PSEL && PENABLE;
  wire [2:0] off    = PADDR[4:2];
  wire       mapped = (off <= ISR);
  wire       wr     = access && PWRITE && mapped;
  wire       rd     = access && !PWRITE && mapped;

  wire       tx_en    = ctrl[0];
  wire       rx_en    = ctrl[1];

  // FIFOs
  logic       txf_pop, txf_empty, txf_full;
  logic [7:0] txf_dout;
  logic       rxf_push, rxf_empty, rxf_full;
  logic [7:0] rxf_din, rxf_dout;

  wire txf_push = wr && off == DATA;
  wire rxf_pop  = rd && off == DATA;

  apb_uart_fifo u_txf (.clk(PCLK), .rst_n(PRESETn), .push(txf_push), .din(PWDATA[7:0]), .pop(txf_pop),
                       .dout(txf_dout), .empty(txf_empty), .full(txf_full));
  apb_uart_fifo u_rxf (.clk(PCLK), .rst_n(PRESETn), .push(rxf_push), .din(rxf_din), .pop(rxf_pop),
                       .dout(rxf_dout), .empty(rxf_empty), .full(rxf_full));

  // TX: the frame is built when a byte leaves the FIFO and shifted out LSB first, one bit per `baud` clocks
  logic        tx_busy;
  logic [11:0] tx_sh;
  logic [3:0]  tx_left;         // bits still to send, the current one included
  logic [15:0] tx_cnt;
  logic [11:0] frm;
  logic [3:0]  frm_len;

  always_comb begin
    int unsigned nb;
    logic        par_en, odd, p;
    nb     = 5 + ctrl[3:2];
    par_en = (ctrl[5:4] == 2'd1) || (ctrl[5:4] == 2'd2);
    odd    = (ctrl[5:4] == 2'd2);
    p      = odd;
    frm    = '1;
    frm[0] = 1'b0;
    for (int i = 0; i < 8; i++)
      if (i < nb) begin
        frm[1 + i] = txf_dout[i];
        p          = p ^ txf_dout[i];
      end
    if (par_en) frm[1 + nb] = p;
    frm_len = 1 + nb + par_en + 1 + ctrl[6];
  end

  assign txf_pop = !tx_busy && tx_en && !txf_empty;
  assign tx      = tx_busy ? tx_sh[0] : 1'b1;

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      tx_busy <= 1'b0;
      tx_sh   <= '1;
      tx_left <= '0;
      tx_cnt  <= '0;
    end else if (txf_pop) begin
      tx_busy <= 1'b1;
      tx_sh   <= frm;
      tx_left <= frm_len;
      tx_cnt  <= '0;
    end else if (tx_busy) begin
      if (tx_cnt == baud - 1) begin
        tx_cnt  <= '0;
        tx_sh   <= {1'b1, tx_sh[11:1]};
        tx_left <= tx_left - 1'b1;
        if (tx_left == 1) tx_busy <= 1'b0;
      end else begin
        tx_cnt <= tx_cnt + 1'b1;
      end
    end
  end

  // RX: 2-flop synchronizer, start bit checked again at mid-bit, every bit sampled at mid-bit.
  // Only the first stop bit is checked. After a frame the line must go high before a new start bit.
  typedef enum logic [2:0] {RX_IDLE, RX_START, RX_DATA, RX_PAR, RX_STOP, RX_WAIT_HIGH} rx_st_e;
  rx_st_e      rx_st;
  logic        rx_s1, rx_s2;
  logic [15:0] rx_cnt;
  logic [2:0]  rx_i;
  logic [7:0]  rx_d;
  logic [3:0]  rx_nb;
  logic [1:0]  rx_par;          // format latched at the start bit
  logic        rx_p;            // parity of the data bits received so far
  logic        rx_perr;
  logic        set_perr, set_ferr, set_ovr;

  wire rx_tick = (rx_cnt == 0);

  assign rxf_din = rx_d;

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      rx_s1   <= 1'b1;
      rx_s2   <= 1'b1;
      rx_st   <= RX_WAIT_HIGH;
      rx_cnt  <= '0;
      rx_i    <= '0;
      rx_d    <= '0;
      rx_nb   <= 4'd8;
      rx_par  <= '0;
      rx_p    <= 1'b0;
      rx_perr <= 1'b0;
    end else begin
      rx_s1 <= rx;
      rx_s2 <= rx_s1;
      if (rx_cnt != 0) rx_cnt <= rx_cnt - 1'b1;
      case (rx_st)
        RX_WAIT_HIGH:
          if (rx_s2) rx_st <= RX_IDLE;
        RX_IDLE:
          if (rx_en && !rx_s2) begin
            rx_st  <= RX_START;
            rx_cnt <= (baud >> 1) - 1'b1;
            rx_nb  <= 5 + ctrl[3:2];
            rx_par <= ctrl[5:4];
          end
        RX_START:
          if (rx_tick) begin
            if (rx_s2) rx_st <= RX_IDLE;   // glitch shorter than half a bit
            else begin
              rx_st   <= RX_DATA;
              rx_cnt  <= baud - 1'b1;
              rx_i    <= '0;
              rx_d    <= '0;
              rx_p    <= 1'b0;
              rx_perr <= 1'b0;
            end
          end
        RX_DATA:
          if (rx_tick) begin
            rx_d[rx_i] <= rx_s2;
            rx_p       <= rx_p ^ rx_s2;
            rx_cnt     <= baud - 1'b1;
            rx_i       <= rx_i + 1'b1;
            if (rx_i == rx_nb - 1) rx_st <= (rx_par == 2'd1 || rx_par == 2'd2) ? RX_PAR : RX_STOP;
          end
        RX_PAR:
          if (rx_tick) begin
            rx_perr <= (rx_p ^ rx_s2) != (rx_par == 2'd2);
            rx_cnt  <= baud - 1'b1;
            rx_st   <= RX_STOP;
          end
        RX_STOP:
          if (rx_tick) rx_st <= RX_WAIT_HIGH;
        default:
          rx_st <= RX_WAIT_HIGH;
      endcase
    end
  end

  wire rx_done = (rx_st == RX_STOP) && rx_tick;
  assign rxf_push = rx_done && !rxf_full;
  assign set_perr = rx_done && rx_perr;
  assign set_ferr = rx_done && !rx_s2;
  assign set_ovr  = rx_done && rxf_full;
  wire   set_tovf = txf_push && txf_full;

  // registers
  wire [5:0] isr     = {sticky, txf_empty, !rxf_empty};
  wire [5:2] clr     = (wr && off == ISR) ? 4'hF : 4'h0;   // BUG: any ISR write clears every sticky bit
  wire [5:2] set     = {set_tovf, set_ovr, set_ferr, set_perr};

  assign PREADY  = access;
  assign PSLVERR = access && !mapped;
  assign irq     = |(isr & ier);

  always_comb begin
    case (off)
      DATA:    PRDATA = rxf_empty ? 32'b0 : {24'b0, rxf_dout};
      STATUS:  PRDATA = {27'b0, tx_busy, rxf_full, rxf_empty, txf_full, txf_empty};
      CTRL:    PRDATA = {25'b0, ctrl};
      BAUD:    PRDATA = {16'b0, baud};
      IER:     PRDATA = {26'b0, ier};
      ISR:     PRDATA = {26'b0, isr};
      default: PRDATA = 32'b0;
    endcase
  end

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      ctrl   <= 7'h0C;
      baud   <= 16'h0010;
      ier    <= '0;
      sticky <= '0;
    end else begin
      if (wr && off == CTRL) ctrl <= PWDATA[6:0];
      if (wr && off == BAUD) baud <= PWDATA[15:0];
      if (wr && off == IER)  ier  <= PWDATA[5:0];
      sticky <= (sticky & ~clr) | set;   // a new event wins over a clear
    end
  end

endmodule
