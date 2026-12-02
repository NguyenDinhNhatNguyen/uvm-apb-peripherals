// Register and pin reference model, one step per clock (state before the clock edge).
// It mirrors docs/spec.md: registers, 2 flip-flop synchronizer, rising edge detect, write 1 to clear.
class gp_sb extends uvm_scoreboard;

  `uvm_component_utils(gp_sb)

  uvm_analysis_imp #(gp_cycle, gp_sb) cyc_imp;

  bit [7:0] m_out, m_dir, m_en, m_stat;     // registers
  bit [7:0] s1, s2, d;                      // synchronizer and edge detect
  bit [7:0] last_in, last_out, last_oe;
  bit       last_irq, started;

  int unsigned n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_chk_err, n_collision, n_irq_rise;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
  endfunction

  function void chk_err(string msg);
    n_chk_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void write(gp_cycle c);
    bit        access, wr, mapped;
    bit [2:0]  off;
    bit [31:0] exp_rd;
    bit [7:0]  rise, set, clr;
    bit [7:0]  new_stat;

    if (c.rst) begin
      m_out = 0; m_dir = 0; m_en = 0; m_stat = 0; s1 = 0; s2 = 0; d = 0;
      last_in = 0; last_out = 0; last_oe = 0; last_irq = 0; started = 1;
      return;
    end
    if (!started) return;

    access = c.psel && c.penable;
    off    = c.paddr[4:2];
    mapped = (off <= 3'd4);

    // pins and interrupt, driven by the registers before this edge
    if (c.gpio_out !== m_out) chk_err($sformatf("gpio_out: EXPECTED 0x%02h ACTUAL 0x%02h", m_out, c.gpio_out));
    if (c.gpio_oe  !== m_dir) chk_err($sformatf("gpio_oe: EXPECTED 0x%02h ACTUAL 0x%02h", m_dir, c.gpio_oe));
    if (c.irq !== (|m_stat))  chk_err($sformatf("irq: EXPECTED %0b ACTUAL %0b (INT_STATUS 0x%02h)", |m_stat, c.irq, m_stat));
    if (c.gpio_in !== last_in) `uvm_info(get_name(), $sformatf("PIN gpio_in changed to 0x%02h", c.gpio_in), UVM_NONE)
    if (c.gpio_out !== last_out || c.gpio_oe !== last_oe)
      `uvm_info(get_name(), $sformatf("OUTPUT gpio_out=0x%02h gpio_oe=0x%02h (EXPECTED 0x%02h 0x%02h)", c.gpio_out, c.gpio_oe, m_out, m_dir), UVM_NONE)
    if (c.irq !== last_irq) begin
      if (c.irq) n_irq_rise++;
      `uvm_info(get_name(), $sformatf("IRQ %0b (INT_STATUS 0x%02h)", c.irq, m_stat), UVM_NONE)
    end
    last_in = c.gpio_in; last_out = c.gpio_out; last_oe = c.gpio_oe; last_irq = c.irq;

    // handshake
    if (c.pready !== access)
      chk_err($sformatf("PREADY: EXPECTED %0b ACTUAL %0b", access, c.pready));
    if (c.pslverr !== (access && !mapped))
      chk_err($sformatf("PSLVERR: EXPECTED %0b ACTUAL %0b (offset 0x%02h)", access && !mapped, c.pslverr, {off, 2'b00}));

    // read data
    if (access && !c.pwrite) begin
      case (off)
        3'd0: exp_rd = {24'b0, m_out};
        3'd1: exp_rd = {24'b0, m_dir};
        3'd2: exp_rd = {24'b0, s2};
        3'd3: exp_rd = {24'b0, m_en};
        3'd4: exp_rd = {24'b0, m_stat};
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
    end

    // model update, set and clear use the register values before this edge
    wr   = access && c.pwrite && mapped;
    rise = s2 & ~d;
    set  = rise & m_en;
    clr  = (wr && off == 3'd4) ? c.pwdata[7:0] : 8'h00;
    if ((clr & set) != 0) n_collision++;
    new_stat = (m_stat & ~clr) | set;
    if (access && c.pwrite) begin
      n_wr++;
      if (!mapped) n_unmapped++;
      `uvm_info(get_name(), $sformatf("WRITE offset=0x%02h data=0x%08h %s", {off, 2'b00}, c.pwdata,
                mapped ? ((off == 3'd2) ? "(read only, no effect)" : "(stored)") : "(unmapped, no effect)"), UVM_NONE)
    end
    if (wr && off == 3'd0) m_out = c.pwdata[7:0];
    if (wr && off == 3'd1) m_dir = c.pwdata[7:0];
    if (wr && off == 3'd3) m_en  = c.pwdata[7:0];
    m_stat = new_stat;
    d = s2; s2 = s1; s1 = c.gpio_in;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: reads=%0d read_matched=%0d read_mismatched=%0d writes=%0d unmapped_accesses=%0d check_errors=%0d clear_vs_edge_collisions=%0d irq_rises=%0d",
              n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_chk_err, n_collision, n_irq_rise), UVM_NONE)
  endfunction

endclass
