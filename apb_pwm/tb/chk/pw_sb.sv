// Model of apb_pwm, one step per clock (state before the clock edge), written from the rules of docs/spec.md.
// The pwm pins, PREADY, PSLVERR and every read are compared at every clock.
class pw_sb extends uvm_scoreboard;

  `uvm_component_utils(pw_sb)

  uvm_analysis_imp #(pw_cycle, pw_sb) cyc_imp;

  // register (shadow) values, active values and the counter
  bit [4:0]    m_ctrl;
  bit [15:0]   m_per_s, m_per_a, m_cnt;
  bit [15:0]   m_duty_s [4], m_duty_a [4];
  bit          started;
  int unsigned n_clk, n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_pin_err, n_cycles, n_mid_wr;

  // coverage variables
  bit [2:0]    c_off;
  bit          c_wr;
  bit [1:0]    c_dcls;       // 0 zero, 1 partial, 2 equal to the period, 3 full
  bit          c_pol;
  bit [1:0]    c_pcls;       // 0 one clock, 1 two to four clocks, 2 five clocks or more
  bit          c_mid;

  covergroup cg_acc;
    cp_off: coverpoint c_off { bins ctrl = {0}; bins period = {1}; bins duty0 = {2}; bins duty1 = {3}; bins duty2 = {4}; bins duty3 = {5}; bins unmapped = {6, 7}; }
    cp_wr:  coverpoint c_wr  { bins rd = {0}; bins wr = {1}; }
    cx: cross cp_off, cp_wr;
  endgroup

  covergroup cg_cyc;
    cp_d: coverpoint c_dcls { bins zero = {0}; bins partial = {1}; bins eq_period = {2}; bins full = {3}; }
    cp_p: coverpoint c_pol  { bins normal = {0}; bins inverted = {1}; }
    cp_l: coverpoint c_pcls { bins l1 = {0}; bins l2_4 = {1}; bins l5_up = {2}; }
    cx_dp: cross cp_d, cp_p;
  endgroup

  covergroup cg_mid;
    cp_m: coverpoint c_mid { bins start_of_cycle_or_disabled = {0}; bins mid_cycle = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_acc  = new;
    cg_cyc  = new;
    cg_mid  = new;
  endfunction

  function void pin_err(string msg);
    n_pin_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void reset_model();
    m_ctrl = 0; m_per_s = 0; m_per_a = 0; m_cnt = 0;
    for (int i = 0; i < 4; i++) begin m_duty_s[i] = 0; m_duty_a[i] = 0; end
  endfunction

  function void write(pw_cycle c);
    bit        access, wr, mapped, en_old;
    bit [2:0]  off;
    bit [31:0] exp_rd;
    bit [3:0]  exp_pwm;
    bit [15:0] per_s_old, duty_s_old [4];

    if (c.rst) begin
      reset_model();
      started = 1;
      return;
    end
    if (!started) return;
    n_clk++;

    access = c.psel && c.penable;
    off    = c.paddr[4:2];
    mapped = (off <= 3'd5);

    // outputs, from the state before this edge
    for (int i = 0; i < 4; i++) exp_pwm[i] = (m_ctrl[0] && (m_cnt < m_duty_a[i])) ^ m_ctrl[1 + i];
    if (c.pwm !== exp_pwm)
      pin_err($sformatf("CLOCK #%0d pwm: EXPECTED 0b%04b ACTUAL 0b%04b (ctrl=0x%02h cnt=%0d period_a=%0d duty_a=%0d,%0d,%0d,%0d)",
              n_clk, exp_pwm, c.pwm, m_ctrl, m_cnt, m_per_a, m_duty_a[0], m_duty_a[1], m_duty_a[2], m_duty_a[3]));
    if (c.pready !== access) pin_err($sformatf("PREADY: EXPECTED %0b ACTUAL %0b", access, c.pready));
    if (c.pslverr !== (access && !mapped))
      pin_err($sformatf("PSLVERR: EXPECTED %0b ACTUAL %0b (offset 0x%02h)", access && !mapped, c.pslverr, {off, 2'b00}));

    // read data (the register value, not the active value)
    if (access && !c.pwrite) begin
      case (off)
        3'd0: exp_rd = {27'b0, m_ctrl};
        3'd1: exp_rd = {16'b0, m_per_s};
        3'd2: exp_rd = {16'b0, m_duty_s[0]};
        3'd3: exp_rd = {16'b0, m_duty_s[1]};
        3'd4: exp_rd = {16'b0, m_duty_s[2]};
        3'd5: exp_rd = {16'b0, m_duty_s[3]};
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

    // coverage of this clock
    if (access) begin
      c_off = off; c_wr = c.pwrite;
      cg_acc.sample();
      if (c.pwrite && off >= 3'd1 && off <= 3'd5 && m_ctrl[0]) begin
        c_mid = (m_cnt != 0);
        if (c_mid) n_mid_wr++;
        cg_mid.sample();
      end
    end
    if (m_ctrl[0] && m_cnt == 0) begin
      n_cycles++;
      c_pcls = (m_per_a == 0) ? 2'd0 : (m_per_a <= 3) ? 2'd1 : 2'd2;
      for (int i = 0; i < 4; i++) begin
        c_dcls = (m_duty_a[i] == 0) ? 2'd0 : (m_duty_a[i] > m_per_a) ? 2'd3 : (m_duty_a[i] == m_per_a) ? 2'd2 : 2'd1;
        c_pol  = m_ctrl[1 + i];
        cg_cyc.sample();
      end
    end

    // model update: the load of the active values uses the register values before this write
    en_old    = m_ctrl[0];
    per_s_old = m_per_s;
    for (int i = 0; i < 4; i++) duty_s_old[i] = m_duty_s[i];
    wr = access && c.pwrite && mapped;
    if (access && c.pwrite) begin
      n_wr++;
      if (!mapped) n_unmapped++;
      `uvm_info(get_name(), $sformatf("WRITE offset=0x%02h data=0x%08h %s", {off, 2'b00}, c.pwdata, mapped ? "(stored)" : "(unmapped, no effect)"), UVM_NONE)
    end
    if (wr) begin
      case (off)
        3'd0: m_ctrl = c.pwdata[4:0];
        3'd1: m_per_s = c.pwdata[15:0];
        3'd2: m_duty_s[0] = c.pwdata[15:0];
        3'd3: m_duty_s[1] = c.pwdata[15:0];
        3'd4: m_duty_s[2] = c.pwdata[15:0];
        3'd5: m_duty_s[3] = c.pwdata[15:0];
      endcase
    end
    if (!en_old || m_cnt == m_per_a) begin
      m_cnt = 0;
      m_per_a = per_s_old;
      for (int i = 0; i < 4; i++) m_duty_a[i] = duty_s_old[i];
    end else m_cnt = m_cnt + 1;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: clocks=%0d reads=%0d reads_ok=%0d reads_bad=%0d pin_errors=%0d writes=%0d unmapped=%0d pwm_cycles=%0d mid_cycle_writes=%0d cg_acc=%0.1f%% cg_cyc=%0.1f%% cg_mid=%0.1f%%",
              n_clk, n_rd, n_rd_ok, n_rd_bad, n_pin_err, n_wr, n_unmapped, n_cycles, n_mid_wr,
              cg_acc.get_inst_coverage(), cg_cyc.get_inst_coverage(), cg_mid.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
