// Scoreboard for the rules of docs/spec.md, from three streams:
//   APB transfers (VIP monitor): register model of CTRL, BAUD, IER, the sticky ISR bits and the RX FIFO,
//   frames on tx (passive UART monitor): every byte written to DATA, in order, with no parity or stop error,
//   frames sent on rx (UART driver): the byte and the errors the DUT must record.
// TX FIFO level: while tx_en is 1 the FIFO drains at a rate the model does not track, so the tests write
// DATA only when STATUS.tx_full is 0. While tx_en is 0 the level is exact, and the tests clear tx_en only
// when the transmitter is idle and its FIFO empty. The model counts the bytes held in that state.
`uvm_analysis_imp_decl(_apb)
`uvm_analysis_imp_decl(_tx)
`uvm_analysis_imp_decl(_rx)
class ua_sb extends uvm_scoreboard;

  `uvm_component_utils(ua_sb)

  uvm_analysis_imp_apb #(apb_item, ua_sb)  apb_imp;
  uvm_analysis_imp_tx  #(uart_item, ua_sb) tx_imp;
  uvm_analysis_imp_rx  #(uart_item, ua_sb) rx_imp;

  virtual ua_if vif;

  localparam int DEPTH = 8;

  bit [6:0]    ctrl = 7'h0C;
  bit [15:0]   baud = 16'h0010;
  bit [5:0]    ier;
  bit [5:2]    sticky;
  bit [7:0]    tx_q[$];        // bytes written, waiting for their frame on tx
  int unsigned tx_held;        // bytes in the TX FIFO while tx_en is 0
  bit [7:0]    rx_q[$];        // RX FIFO
  realtime     rst_time;       // start of the last reset
  int unsigned n_apb, n_tx, n_rx, n_err;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    apb_imp = new("apb_imp", this);
    tx_imp  = new("tx_imp", this);
    rx_imp  = new("rx_imp", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ua_if)::get(this, "", "UA_VIF", vif))
      `uvm_fatal(get_name(), "no UA_VIF")
  endfunction

  // R2: a reset sets the registers, empties the FIFOs and ends both frames
  task run_phase(uvm_phase phase);
    forever begin
      @(negedge vif.rst_n);
      ctrl = 7'h0C; baud = 16'h0010; ier = 0; sticky = 0; tx_held = 0;
      tx_q.delete(); rx_q.delete();
      rst_time = $realtime;
    end
  endtask

  function void error(string msg);
    n_err++;
    `uvm_error("UA_SB", msg)
  endfunction

  function void exp(string what, bit [31:0] e, bit [31:0] a);
    if (e != a) error($sformatf("%s: EXPECTED 0x%0h ACTUAL 0x%0h", what, e, a));
  endfunction

  function void write_apb(apb_item t);
    bit [2:0] off    = t.addr[4:2];
    bit       mapped = (off <= 5);
    n_apb++;
    exp($sformatf("PSLVERR at 0x%02h", t.addr), !mapped, t.slverr);
    if (!mapped) return;
    if (t.write) begin
      case (off)
        0: if (!ctrl[0] && tx_held == DEPTH) sticky[5] = 1;
           else begin
             tx_q.push_back(t.data[7:0]);
             if (!ctrl[0]) tx_held++;
           end
        2: begin
             if (ctrl[0] != t.data[0]) tx_held = 0;   // see the TX FIFO rule above
             ctrl = t.data[6:0];
           end
        3: baud = t.data[15:0];
        4: ier = t.data[5:0];
        5: sticky &= ~t.data[5:2];
        default: ;
      endcase
    end
    else begin
      case (off)
        0: exp("DATA read", rx_q.size() ? rx_q.pop_front() : 8'h00, t.data);
        1: begin
             exp("STATUS rx_empty, rx_full", {rx_q.size() == DEPTH, rx_q.size() == 0}, t.data[3:2]);
             if (!ctrl[0]) exp("STATUS tx_empty, tx_full with tx_en 0", {tx_held == DEPTH, tx_held == 0}, t.data[1:0]);
             exp("STATUS unused bits", 0, t.data[31:5]);
           end
        2: exp("CTRL", ctrl, t.data);
        3: exp("BAUD", baud, t.data);
        4: exp("IER", ier, t.data);
        5: begin
             exp("ISR sticky bits", sticky, t.data[5:2]);
             exp("ISR rx_not_empty", rx_q.size() != 0, t.data[0]);
             if (!ctrl[0]) exp("ISR tx_empty with tx_en 0", tx_held == 0, t.data[1]);
             exp("ISR unused bits", 0, t.data[31:6]);
             exp("irq at the ISR read", |(t.data[5:0] & ier), vif.irq);
           end
        default: ;
      endcase
    end
  endfunction

  function void write_tx(uart_item t);
    bit [7:0] e, m;
    if (t.get_begin_time() < rst_time) return;   // cut by a reset
    n_tx++;
    if (!tx_q.size()) begin
      error($sformatf("frame on tx with no byte written: %s", t.convert2string()));
      return;
    end
    e = tx_q.pop_front();
    m = (1 << t.data_bits) - 1;
    if (t.data != (e & m) || t.parity_err || t.frame_err)
      error($sformatf("tx frame %0d: EXPECTED data=0x%02h no error ACTUAL %s", n_tx, e & m, t.convert2string()));
  endfunction

  function void write_rx(uart_item s);
    if (!ctrl[1]) return;   // rx_en 0: the frame is ignored
    n_rx++;
    if (s.parity_err) sticky[2] = 1;
    if (s.frame_err)  sticky[3] = 1;
    if (rx_q.size() == DEPTH) sticky[4] = 1;
    else rx_q.push_back(s.data);
  endfunction

  function void check_phase(uvm_phase phase);
    if (tx_q.size())
      error($sformatf("%0d bytes written to DATA never seen on tx", tx_q.size()));
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("UA_SB", $sformatf("summary: %0d APB transfers, %0d tx frames, %0d rx frames checked, %0d errors",
              n_apb, n_tx, n_rx, n_err), UVM_NONE)
  endfunction

endclass
