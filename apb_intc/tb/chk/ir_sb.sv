// Register model of apb_intc, one step per clock (state before the clock edge), written from the rules of docs/spec.md.
// The priority is found with a loop from source 0 up, the RTL uses a casez.
class ir_sb extends uvm_scoreboard;

  `uvm_component_utils(ir_sb)

  uvm_analysis_imp #(ir_cycle, ir_sb) cyc_imp;

  bit [7:0]    m_mask, m_edge, m_lat, m_prev;
  bit          started, last_irq;
  int unsigned n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_pin_err, n_irq_rise, n_clr_eff, n_clr_race;

  // coverage variables
  bit [2:0]    c_off;
  bit          c_wr;
  bit          c_mode, c_mk, c_in;
  bit [2:0]    c_id;
  bit          c_multi;
  bit [1:0]    c_clr;

  covergroup cg_access;
    cp_off: coverpoint c_off { bins raw = {0}; bins mask = {1}; bins pend = {2}; bins clear = {3}; bins edge_sel = {4}; bins id = {5}; bins unmapped = {6, 7}; }
    cp_wr:  coverpoint c_wr  { bins rd = {0}; bins wr = {1}; }
    cx: cross cp_off, cp_wr;
  endgroup

  covergroup cg_irq;
    cp_mode: coverpoint c_mode { bins level = {0}; bins edge_s = {1}; }
    cp_mk:   coverpoint c_mk   { bins masked = {0}; bins enabled = {1}; }
    cp_in:   coverpoint c_in   { bins low = {0}; bins high = {1}; }
    cx: cross cp_mode, cp_mk, cp_in;
  endgroup

  covergroup cg_prio;
    cp_id: coverpoint c_id { bins id[] = {[0:7]}; }
    cp_multi: coverpoint c_multi { bins single = {0}; bins several = {1}; }
    cx: cross cp_id, cp_multi { ignore_bins last_with_others = binsof(cp_id) intersect {7} && binsof(cp_multi) intersect {1}; }
  endgroup

  covergroup cg_clr;
    cp_c: coverpoint c_clr { bins cleared_latch = {1}; bins clear_vs_new_edge = {2}; bins clear_nothing_set = {0}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp   = new("cyc_imp", this);
    cg_access = new;
    cg_irq    = new;
    cg_prio   = new;
    cg_clr    = new;
  endfunction

  function void pin_err(string msg);
    n_pin_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void write(ir_cycle c);
    bit        access, wr, mapped;
    bit [2:0]  off;
    bit [31:0] exp_rd;
    bit [7:0]  raw, pend, clr, newe;
    bit        exp_irq, idv;
    bit [2:0]  idn;
    int        cnt;

    if (c.rst) begin
      m_mask = 0; m_edge = 0; m_lat = 0; m_prev = 0; last_irq = 0; started = 1;
      return;
    end
    if (!started) return;

    access = c.psel && c.penable;
    off    = c.paddr[4:2];
    mapped = (off <= 3'd5);

    raw  = (m_edge & m_lat) | (~m_edge & c.src);
    pend = raw & m_mask;
    idv = 0; idn = 0; cnt = 0;
    for (int i = 7; i >= 0; i--) if (pend[i]) begin idv = 1; idn = i; end
    for (int i = 0; i < 8; i++) if (pend[i]) cnt++;

    // output
    exp_irq = |pend;
    if (c.irq !== exp_irq) pin_err($sformatf("irq: EXPECTED %0b ACTUAL %0b (RAW 0x%02h MASK 0x%02h)", exp_irq, c.irq, raw, m_mask));
    if (c.irq && !last_irq) begin n_irq_rise++; `uvm_info(get_name(), $sformatf("IRQ 1 (PEND=0x%02h)", pend), UVM_NONE) end
    last_irq = c.irq;

    // handshake
    if (c.pready !== access) pin_err($sformatf("PREADY: EXPECTED %0b ACTUAL %0b", access, c.pready));
    if (c.pslverr !== (access && !mapped))
      pin_err($sformatf("PSLVERR: EXPECTED %0b ACTUAL %0b (offset 0x%02h)", access && !mapped, c.pslverr, {off, 2'b00}));

    // read data
    if (access && !c.pwrite) begin
      case (off)
        3'd0: exp_rd = {24'b0, raw};
        3'd1: exp_rd = {24'b0, m_mask};
        3'd2: exp_rd = {24'b0, pend};
        3'd4: exp_rd = {24'b0, m_edge};
        3'd5: exp_rd = {28'b0, idv, idn};
        default: exp_rd = 32'b0;
      endcase
      n_rd++;
      if (!mapped) n_unmapped++;
      if (c.prdata === exp_rd) begin
        n_rd_ok++;
        `uvm_info(get_name(), $sformatf("READ  offset=0x%02h: EXPECTED=0x%08h ACTUAL=0x%08h MATCHED", {off, 2'b00}, exp_rd, c.prdata), UVM_NONE)
      end else begin
        n_rd_bad++;
        `uvm_error(get_name(), $sformatf("READ  offset=0x%02h: EXPECTED=0x%08h ACTUAL=0x%08h MISMATCHED", {off, 2'b00}, exp_rd, c.prdata))
      end
      if (off == 3'd5 && idv) begin c_id = idn; c_multi = (cnt > 1); cg_prio.sample(); end
    end

    // model update
    wr   = access && c.pwrite && mapped;
    clr  = (wr && off == 3'd3) ? c.pwdata[7:0] : 8'h00;
    newe = c.src & ~m_prev;
    if (access && c.pwrite) begin
      n_wr++;
      if (!mapped) n_unmapped++;
      `uvm_info(get_name(), $sformatf("WRITE offset=0x%02h data=0x%08h %s", {off, 2'b00}, c.pwdata,
                mapped ? ((off inside {3'd0, 3'd2, 3'd5}) ? "(read only, no effect)" : "(stored)") : "(unmapped, no effect)"), UVM_NONE)
    end
    if (wr && off == 3'd3) begin
      c_clr = ((clr & newe) != 0) ? 2'd2 : ((clr & m_lat) != 0) ? 2'd1 : 2'd0;
      if (c_clr == 1) n_clr_eff++;
      if (c_clr == 2) n_clr_race++;
      cg_clr.sample();
    end

    // coverage
    for (int i = 0; i < 8; i++) begin
      c_mode = m_edge[i]; c_mk = m_mask[i]; c_in = c.src[i];
      cg_irq.sample();
    end
    if (access) begin
      c_off = off; c_wr = c.pwrite;
      cg_access.sample();
    end

    // apply
    if (wr && off == 3'd1) m_mask = c.pwdata[7:0];
    if (wr && off == 3'd4) m_edge = c.pwdata[7:0];
    m_lat  = (m_lat & ~clr) | newe;
    m_prev = c.src;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: reads=%0d read_matched=%0d read_mismatched=%0d writes=%0d unmapped_accesses=%0d pin_errors=%0d irq_rises=%0d clears_effective=%0d clear_vs_edge=%0d cg_access=%0.1f%% cg_irq=%0.1f%% cg_prio=%0.1f%% cg_clr=%0.1f%%",
              n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_pin_err, n_irq_rise, n_clr_eff, n_clr_race,
              cg_access.get_inst_coverage(), cg_irq.get_inst_coverage(), cg_prio.get_inst_coverage(), cg_clr.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
