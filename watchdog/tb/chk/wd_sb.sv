// Register and counter reference model, one step per clock (state before the clock edge), written from the rules
// of docs/spec.md. A second check measures the time between two wdt_reset pulses on the pin.
class wd_sb extends uvm_scoreboard;

  `uvm_component_utils(wd_sb)

  uvm_analysis_imp #(wd_cycle, wd_sb) cyc_imp;

  localparam bit [7:0] KEY = 8'hA5;

  // model state
  bit        m_en, m_fired, m_bad;
  bit [15:0] m_timeout, m_count;
  bit        m_wdt;          // expected wdt_reset of this clock
  bit        started, last_wdt;

  // pulse period measurement. At every expiry the model records the reload value that was used and whether a write to
  // CTRL or KICK happened since the previous expiry. The pin pulse comes one clock after the expiry and uses these values.
  int unsigned since_pulse;
  bit          touched, pulse_seen, have_prev_expire, pair_valid, pair_touched;
  bit [15:0]   prev_reload, pair_reload;

  int unsigned n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_pin_err, n_expire, n_collision, n_kick_good, n_kick_bad, n_meas_ok, n_meas_bad;

  // coverage variables
  bit [2:0]  c_off;
  bit        c_wr, c_wdt, c_fired, c_bad;
  bit [1:0]  c_kick;         // 0 none, 1 good, 2 bad

  covergroup cg_access;
    cp_reg: coverpoint c_off {
      bins ctrl = {0}; bins timeout = {1}; bins kick = {2}; bins count = {3}; bins status = {4};
      bins unmapped = {[5:7]};
    }
    cp_op: coverpoint c_wr { bins rd = {0}; bins wr = {1}; }
    cx_reg_op: cross cp_reg, cp_op;
  endgroup

  covergroup cg_events;
    cp_wdt:   coverpoint c_wdt   { bins low = {0}; bins pulse = {1}; }
    cp_fired: coverpoint c_fired { bins no = {0}; bins yes = {1}; }
    cp_bad:   coverpoint c_bad   { bins no = {0}; bins yes = {1}; }
  endgroup

  covergroup cg_kick;
    cp_kick: coverpoint c_kick { bins good = {1}; bins bad = {2}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp   = new("cyc_imp", this);
    cg_access = new;
    cg_events = new;
    cg_kick   = new;
  endfunction

  function void pin_err(string msg);
    n_pin_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void write(wd_cycle c);
    bit        access, wr, mapped, ctrl_wr, en_rising, kick, good_kick, bad_kick, expire, clr0, clr1;
    bit [2:0]  off;
    bit [31:0] exp_rd;
    bit [15:0] n_count;
    bit        n_en;

    if (c.rst) begin
      m_en = 0; m_fired = 0; m_bad = 0; m_timeout = 0; m_count = 0; m_wdt = 0;
      last_wdt = 0; started = 1; touched = 0; pulse_seen = 0; since_pulse = 0; have_prev_expire = 0; pair_valid = 0; pair_touched = 0;
      return;
    end
    if (!started) return;

    access = c.psel && c.penable;
    off    = c.paddr[4:2];
    mapped = (off <= 3'd4);

    // output pin
    if (c.wdt !== m_wdt) pin_err($sformatf("wdt_reset: EXPECTED %0b ACTUAL %0b (COUNT %0d)", m_wdt, c.wdt, m_count));
    if (c.wdt && !last_wdt) begin
      if (pulse_seen && pair_valid && !pair_touched) begin
        if (since_pulse == pair_reload + 1) begin
          n_meas_ok++;
          `uvm_info(get_name(), $sformatf("WDT RESET pulse: measured period %0d clocks, TIMEOUT %0d + 1  MATCHED", since_pulse, pair_reload), UVM_NONE)
        end else begin
          n_meas_bad++;
          `uvm_error(get_name(), $sformatf("WDT RESET pulse: measured period %0d clocks, TIMEOUT %0d + 1  MISMATCHED", since_pulse, pair_reload))
        end
      end else
        `uvm_info(get_name(), "WDT RESET pulse", UVM_NONE)
      pulse_seen = 1; since_pulse = 0;
    end
    since_pulse++;
    last_wdt = c.wdt;

    // handshake
    if (c.pready !== access) pin_err($sformatf("PREADY: EXPECTED %0b ACTUAL %0b", access, c.pready));
    if (c.pslverr !== (access && !mapped))
      pin_err($sformatf("PSLVERR: EXPECTED %0b ACTUAL %0b (offset 0x%02h)", access && !mapped, c.pslverr, {off, 2'b00}));

    // read data
    if (access && !c.pwrite) begin
      case (off)
        3'd0: exp_rd = {31'b0, m_en};
        3'd1: exp_rd = {16'b0, m_timeout};
        3'd2: exp_rd = 32'b0;
        3'd3: exp_rd = {16'b0, m_count};
        3'd4: exp_rd = {30'b0, m_bad, m_fired};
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

    // model update
    wr        = access && c.pwrite && mapped;
    ctrl_wr   = wr && off == 3'd0;
    en_rising = ctrl_wr && !m_en && c.pwdata[0];
    kick      = wr && off == 3'd2;
    good_kick = kick && (c.pwdata[7:0] == KEY);
    bad_kick  = kick && (c.pwdata[7:0] != KEY);
    expire    = m_en && (m_count == 16'd0) && !good_kick;
    clr0      = wr && off == 3'd4 && c.pwdata[0];
    clr1      = wr && off == 3'd4 && c.pwdata[1];
    if (access && c.pwrite) begin
      n_wr++;
      if (!mapped) n_unmapped++;
      `uvm_info(get_name(), $sformatf("WRITE offset=0x%02h data=0x%08h %s", {off, 2'b00}, c.pwdata,
                !mapped ? "(unmapped, no effect)" : (off == 3'd2) ? (good_kick ? "(KICK, right key)" : "(KICK, wrong key)") :
                (off == 3'd3) ? "(read only, no effect)" : "(stored)"), UVM_NONE)
    end
    if (wr && (off == 3'd0 || off == 3'd2)) touched = 1;   // a write to CTRL or KICK spoils the period measurement

    n_count = m_count;
    if (en_rising) n_count = m_timeout;
    else if (m_en) begin
      if (good_kick)          n_count = m_timeout;
      else if (m_count == 0)  n_count = m_timeout;
      else                    n_count = m_count - 1;
    end
    n_en = ctrl_wr ? c.pwdata[0] : m_en;

    if (expire) begin
      pair_touched = touched; pair_reload = prev_reload; pair_valid = have_prev_expire;
      touched = 0; prev_reload = m_timeout; have_prev_expire = 1;
      n_expire++;
      `uvm_info(get_name(), "WATCHDOG expired: FIRED set, wdt_reset next clock, counter reloaded", UVM_NONE)
    end
    if (m_en && m_count == 0 && good_kick) begin
      n_collision++;
      `uvm_info(get_name(), "KICK in the same clock as the expiry: the kick wins", UVM_NONE)
    end
    if (good_kick && m_en) n_kick_good++;
    if (bad_kick) n_kick_bad++;

    // coverage
    c_wdt = c.wdt; c_fired = m_fired; c_bad = m_bad;
    cg_events.sample();
    if (access) begin
      c_off = off; c_wr = c.pwrite;
      cg_access.sample();
    end
    if (kick) begin c_kick = good_kick ? 2'd1 : 2'd2; cg_kick.sample(); end

    // apply
    if (wr && off == 3'd1) m_timeout = c.pwdata[15:0];
    m_wdt   = expire;
    m_fired = (m_fired && !clr0) || expire;
    m_bad   = (m_bad && !clr1) || bad_kick;
    m_count = n_count;
    m_en    = n_en;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: reads=%0d read_matched=%0d read_mismatched=%0d writes=%0d unmapped_accesses=%0d pin_errors=%0d expirations=%0d good_kicks=%0d bad_kicks=%0d kick_vs_expiry_collisions=%0d period_measure_ok=%0d period_measure_bad=%0d cg_access=%0.1f%% cg_events=%0.1f%% cg_kick=%0.1f%%",
              n_rd, n_rd_ok, n_rd_bad, n_wr, n_unmapped, n_pin_err, n_expire, n_kick_good, n_kick_bad, n_collision, n_meas_ok, n_meas_bad,
              cg_access.get_inst_coverage(), cg_events.get_inst_coverage(), cg_kick.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
