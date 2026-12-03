// Register, timer and PWM reference model, one step per clock (state before the clock edge), written from the
// rules of docs/spec.md. A second, independent check measures the PWM high time and period on the pin.
class tm_sb extends uvm_scoreboard;

  `uvm_component_utils(tm_sb)

  uvm_analysis_imp #(tm_cycle, tm_sb) cyc_imp;

  // model state
  bit [15:0] m_load, m_count, m_period, m_duty, m_pcnt;
  bit [3:0]  m_ctrl;
  bit        m_exp;
  bit        started, last_irq, last_pwm;

  // PWM measurement. A write to CTRL, PERIOD or DUTY spoils a measurement: cfg_chg_h is kept until the end of the
  // pulse (it covers a change in the low time before the pulse), cfg_chg_p is kept until the next rising edge.
  int unsigned high_len, period_len;
  bit          cfg_chg_h, cfg_chg_p, rise_seen, in_high, rise_tainted;   // rise_tainted: the previous rising edge followed a config change

  int unsigned n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_pin_err, n_expired, n_collision, n_meas_ok, n_meas_bad;

  // coverage variables
  bit [2:0]  c_off;
  bit        c_wr, c_slverr, c_irq, c_pwm, c_oneshot;
  bit [1:0]  c_duty_kind;   // 0 zero, 1 partial, 2 full

  covergroup cg_access;
    cp_reg: coverpoint c_off {
      bins load = {0}; bins ctrl = {1}; bins count = {2}; bins status = {3}; bins period = {4}; bins duty = {5};
      bins unmapped = {[6:7]};
    }
    cp_op: coverpoint c_wr { bins rd = {0}; bins wr = {1}; }
    cx_reg_op: cross cp_reg, cp_op;
  endgroup

  covergroup cg_state;
    cp_irq: coverpoint c_irq { bins low = {0}; bins high = {1}; }
    cp_pwm: coverpoint c_pwm { bins low = {0}; bins high = {1}; }
  endgroup

  covergroup cg_duty;
    cp_duty_kind: coverpoint c_duty_kind { bins zero = {0}; bins partial = {1}; bins full = {2}; }
  endgroup

  covergroup cg_expire;
    cp_oneshot: coverpoint c_oneshot { bins periodic = {0}; bins oneshot = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp   = new("cyc_imp", this);
    cg_access = new;
    cg_state  = new;
    cg_duty   = new;
    cg_expire = new;
  endfunction

  function void pin_err(string msg);
    n_pin_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void write(tm_cycle c);
    bit        access, wr, mapped, ctrl_wr, en_rising, timeout, clr;
    bit [2:0]  off;
    bit [31:0] exp_rd;
    bit [15:0] n_count, n_pcnt;
    bit [3:0]  n_ctrl;
    bit        n_exp, exp_irq, exp_pwm;

    if (c.rst) begin
      m_load = 0; m_count = 0; m_period = 0; m_duty = 0; m_pcnt = 0; m_ctrl = 0; m_exp = 0;
      last_irq = 0; last_pwm = 0; started = 1; rise_seen = 0; in_high = 0; cfg_chg_h = 0; cfg_chg_p = 0; rise_tainted = 0;
      return;
    end
    if (!started) return;

    access = c.psel && c.penable;
    off    = c.paddr[4:2];
    mapped = (off <= 3'd5);

    // outputs, driven by the registers before this edge
    exp_irq = m_exp && m_ctrl[1];
    exp_pwm = m_ctrl[2] && (m_pcnt < m_duty);
    if (c.irq !== exp_irq) pin_err($sformatf("irq: EXPECTED %0b ACTUAL %0b", exp_irq, c.irq));
    if (c.pwm !== exp_pwm) pin_err($sformatf("pwm_out: EXPECTED %0b ACTUAL %0b (PWM counter %0d, DUTY %0d, PERIOD %0d)", exp_pwm, c.pwm, m_pcnt, m_duty, m_period));
    if (c.irq !== last_irq) `uvm_info(get_name(), $sformatf("IRQ %0b (EXPIRED=%0b IRQ_EN=%0b)", c.irq, m_exp, m_ctrl[1]), UVM_NONE)
    last_irq = c.irq;

    // handshake
    if (c.pready !== access) pin_err($sformatf("PREADY: EXPECTED %0b ACTUAL %0b", access, c.pready));
    if (c.pslverr !== (access && !mapped))
      pin_err($sformatf("PSLVERR: EXPECTED %0b ACTUAL %0b (offset 0x%02h)", access && !mapped, c.pslverr, {off, 2'b00}));

    // read data
    if (access && !c.pwrite) begin
      case (off)
        3'd0: exp_rd = {16'b0, m_load};
        3'd1: exp_rd = {28'b0, m_ctrl};
        3'd2: exp_rd = {16'b0, m_count};
        3'd3: exp_rd = {31'b0, m_exp};
        3'd4: exp_rd = {16'b0, m_period};
        3'd5: exp_rd = {16'b0, m_duty};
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

    // PWM measurement on the pin (independent of the model of the counter)
    if (c.pwm && !last_pwm) begin                             // rising edge
      if (rise_seen && !cfg_chg_p && !rise_tainted) begin
        if (period_len == m_period) n_meas_ok++;
        else begin
          n_meas_bad++;
          `uvm_error(get_name(), $sformatf("PWM measured period %0d clocks, PERIOD register %0d", period_len, m_period))
        end
      end
      rise_tainted = cfg_chg_p;     // a pulse that follows a config change can be cut short, so the next period is not measured
      rise_seen = 1; cfg_chg_p = 0; period_len = 0; high_len = 0; in_high = 1;
    end
    if (!c.pwm && last_pwm && in_high) begin                  // falling edge
      if (!cfg_chg_h && m_duty < m_period) begin
        if (high_len == m_duty) begin
          n_meas_ok++;
          `uvm_info(get_name(), $sformatf("PWM measured high time %0d clocks, DUTY register %0d, period %0d  MATCHED", high_len, m_duty, m_period), UVM_NONE)
        end else begin
          n_meas_bad++;
          `uvm_error(get_name(), $sformatf("PWM measured high time %0d clocks, DUTY register %0d  MISMATCHED", high_len, m_duty))
        end
      end
      in_high = 0;
      cfg_chg_h = 0;
    end
    if (c.pwm) high_len++;
    if (rise_seen) period_len++;
    last_pwm = c.pwm;

    // model update
    wr        = access && c.pwrite && mapped;
    ctrl_wr   = wr && off == 3'd1;
    en_rising = ctrl_wr && !m_ctrl[0] && c.pwdata[0];
    timeout   = m_ctrl[0] && (m_count == 16'd0);
    clr       = wr && off == 3'd3 && c.pwdata[0];
    if (access && c.pwrite) begin
      n_wr++;
      if (!mapped) n_unmapped++;
      `uvm_info(get_name(), $sformatf("WRITE offset=0x%02h data=0x%08h %s", {off, 2'b00}, c.pwdata,
                mapped ? ((off == 3'd2) ? "(read only, no effect)" : "(stored)") : "(unmapped, no effect)"), UVM_NONE)
    end
    if (wr && off inside {3'd1, 3'd4, 3'd5}) begin cfg_chg_h = 1; cfg_chg_p = 1; end   // CTRL, PERIOD, DUTY

    n_count = m_count;
    n_ctrl  = m_ctrl;
    if (en_rising) n_count = m_load;
    else if (m_ctrl[0]) begin
      if (m_count != 0)       n_count = m_count - 1;
      else if (m_ctrl[3])     begin if (!ctrl_wr) n_ctrl[0] = 1'b0; end
      else                    n_count = m_load;
    end
    if (ctrl_wr) n_ctrl = c.pwdata[3:0];
    n_exp = (m_exp && !clr) || timeout;
    if (timeout) begin
      n_expired++;
      c_oneshot = m_ctrl[3];
      cg_expire.sample();
      `uvm_info(get_name(), $sformatf("TIMER expired (%s)", m_ctrl[3] ? "one-shot" : "periodic, reload"), UVM_NONE)
      if (clr) n_collision++;
    end
    if (m_ctrl[2]) n_pcnt = (m_pcnt + 16'd1 >= m_period) ? 16'd0 : m_pcnt + 16'd1;
    else           n_pcnt = 16'd0;

    // coverage
    c_irq = c.irq; c_pwm = c.pwm;
    cg_state.sample();
    if (m_ctrl[2]) begin
      c_duty_kind = (m_duty == 0) ? 2'd0 : (m_duty >= m_period) ? 2'd2 : 2'd1;
      cg_duty.sample();
    end
    if (access) begin
      c_off = off; c_wr = c.pwrite; c_slverr = c.pslverr;
      cg_access.sample();
    end

    // apply
    if (wr && off == 3'd0) m_load   = c.pwdata[15:0];
    if (wr && off == 3'd4) m_period = c.pwdata[15:0];
    if (wr && off == 3'd5) m_duty   = c.pwdata[15:0];
    m_count = n_count; m_ctrl = n_ctrl; m_exp = n_exp; m_pcnt = n_pcnt;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: reads=%0d read_matched=%0d read_mismatched=%0d writes=%0d unmapped_accesses=%0d pin_errors=%0d expirations=%0d clear_vs_expiry_collisions=%0d pwm_measure_ok=%0d pwm_measure_bad=%0d cg_access=%0.1f%% cg_state=%0.1f%% cg_duty=%0.1f%% cg_expire=%0.1f%%",
              n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_pin_err, n_expired, n_collision, n_meas_ok, n_meas_bad,
              cg_access.get_inst_coverage(), cg_state.get_inst_coverage(), cg_duty.get_inst_coverage(), cg_expire.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
