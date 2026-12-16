// Functional coverage of the DUT registers. The frame format cross (data bits x parity x stop bits)
// is collected by the uart_cov of the VIP agents on tx and rx.
class ua_cov extends uvm_subscriber #(apb_item);

  `uvm_component_utils(ua_cov)

  virtual ua_if vif;

  bit [2:0]  off;
  bit        is_wr, slverr, irq;
  bit [31:0] d;

  covergroup cg_access;
    cp_reg: coverpoint off {
      bins data = {0}; bins status = {1}; bins ctrl = {2}; bins baud = {3}; bins ier = {4}; bins isr = {5};
      bins unmapped = {[6:7]};
    }
    cp_op: coverpoint is_wr { bins rd = {0}; bins wr = {1}; }
    cx_reg_op: cross cp_reg, cp_op;
    cp_slverr: coverpoint slverr { bins no = {0}; bins yes = {1}; }
  endgroup

  covergroup cg_baud;
    cp_baud: coverpoint d[15:0] { bins b4 = {4}; bins b5_15 = {[5:15]}; bins b16 = {16}; bins above16 = {[17:$]}; }
  endgroup

  // each ISR cause seen set at a read, with irq high or low
  covergroup cg_isr;
    cp_rx_ne:  coverpoint d[0] { bins set = {1}; }
    cp_tx_e:   coverpoint d[1] { bins set = {1}; }
    cp_perr:   coverpoint d[2] { bins set = {1}; }
    cp_ferr:   coverpoint d[3] { bins set = {1}; }
    cp_ovr:    coverpoint d[4] { bins set = {1}; }
    cp_tovf:   coverpoint d[5] { bins set = {1}; }
    cp_irq:    coverpoint irq  { bins low = {0}; bins high = {1}; }
  endgroup

  covergroup cg_status;
    cp_tx_full:  coverpoint d[1] { bins full = {1}; }
    cp_rx_full:  coverpoint d[3] { bins full = {1}; }
    cp_tx_busy:  coverpoint d[4] { bins idle = {0}; bins busy = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg_access = new();
    cg_baud   = new();
    cg_isr    = new();
    cg_status = new();
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ua_if)::get(this, "", "UA_VIF", vif))
      `uvm_fatal(get_name(), "no UA_VIF")
  endfunction

  function void write(apb_item t);
    off    = t.addr[4:2];
    is_wr  = t.write;
    slverr = t.slverr;
    d      = t.data;
    irq    = vif.irq;
    cg_access.sample();
    if (t.slverr) return;
    if (is_wr && off == 3) cg_baud.sample();
    if (!is_wr && off == 5) cg_isr.sample();
    if (!is_wr && off == 1) cg_status.sample();
  endfunction

endclass
