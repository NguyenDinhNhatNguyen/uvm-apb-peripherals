// Environment, agent configuration and the register and line helpers used by every test.
class ua_base_test extends uvm_test;

  `uvm_component_utils(ua_base_test)

  ua_env   env_h;
  ua_cfg   tb_cfg;
  apb_cfg  apb_c;
  uart_cfg tx_c, rx_c;
  virtual ua_if ua_vif;
  int      n_cp;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tb_cfg = ua_cfg::type_id::create("tb_cfg");
    apb_c  = apb_cfg::type_id::create("apb_c");
    tx_c   = uart_cfg::type_id::create("tx_c");
    rx_c   = uart_cfg::type_id::create("rx_c");
    if (!uvm_config_db #(virtual apb_if)::get(this, "", "APB_VIF", apb_c.vif)) `uvm_fatal(get_name(), "no APB_VIF")
    if (!uvm_config_db #(virtual uart_if)::get(this, "", "TX_VIF", tx_c.vif))  `uvm_fatal(get_name(), "no TX_VIF")
    if (!uvm_config_db #(virtual uart_if)::get(this, "", "RX_VIF", rx_c.vif))  `uvm_fatal(get_name(), "no RX_VIF")
    if (!uvm_config_db #(virtual ua_if)::get(this, "", "UA_VIF", ua_vif))      `uvm_fatal(get_name(), "no UA_VIF")
    apb_c.apb4      = 0;
    tx_c.is_active  = UVM_PASSIVE;
    tx_c.data_bits  = 8;            // reset value of CTRL
    rx_c.data_bits  = 8;
    uvm_config_db #(apb_cfg)::set(this, "env.apb", "cfg", apb_c);
    uvm_config_db #(uart_cfg)::set(this, "env.tx_agt", "cfg", tx_c);
    uvm_config_db #(uart_cfg)::set(this, "env.rx_agt", "cfg", rx_c);
    env_h = ua_env::type_id::create("env", this);
  endfunction

  function void end_of_elaboration_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("seed %0d", $get_initial_random_seed()), UVM_NONE)
  endfunction

  function int unsigned errs_all();
    uvm_report_server rs = uvm_report_server::get_server();
    return rs.get_severity_count(UVM_ERROR) + rs.get_severity_count(UVM_FATAL);
  endfunction

  // one numbered step in the log; PASS when no error was reported since the count `b0`
  function void checkpoint(string what, int unsigned b0);
    n_cp++;
    `uvm_info("CHECKPOINT", $sformatf("%0d. %s ... %s", n_cp, what, errs_all() == b0 ? "PASS" : "FAIL"), UVM_NONE)
  endfunction

  task uw(uvm_reg r, bit [31:0] v);
    uvm_status_e st;
    r.write(st, v);
    if (st != UVM_IS_OK) `uvm_error(get_name(), $sformatf("write %s status %s", r.get_name(), st.name()))
  endtask

  task ur(uvm_reg r, output bit [31:0] v);
    uvm_status_e   st;
    uvm_reg_data_t d;
    r.read(st, d);
    v = d;
    if (st != UVM_IS_OK) `uvm_error(get_name(), $sformatf("read %s status %s", r.get_name(), st.name()))
  endtask

  // raw APB transfer, for the unmapped offsets
  task apb_raw(bit [31:0] a, bit w, output bit slverr);
    apb_base_seq s = apb_base_seq::type_id::create("s");
    bit [31:0]   d;
    s.set_sequencer(env_h.apb.sequencer);
    if (w) s.write(a, 32'hFFFF_FFFF, slverr);
    else   s.read(a, d, slverr);
  endtask

  task wait_tx_idle();
    bit [31:0] s;
    int unsigned n;
    do begin
      ur(env_h.regs.STATUS, s);
      if (++n == 20000) begin
        `uvm_error(get_name(), "transmitter still busy after 20000 STATUS reads")
        return;
      end
    end while (!s[0] || s[4]);
  endtask

  // write CTRL and BAUD and give the UART agents the same frame format; waits for the transmitter first
  task set_format(int unsigned nb, bit [1:0] par, bit stop2, int unsigned bd, bit tx_en = 1, bit rx_en = 1);
    wait_tx_idle();
    uw(env_h.regs.BAUD, bd);
    uw(env_h.regs.CTRL, {stop2, par, 2'(nb - 5), rx_en, tx_en});
    tx_c.clks_per_bit = bd;       rx_c.clks_per_bit = bd;
    tx_c.data_bits    = nb;       rx_c.data_bits    = nb;
    tx_c.stop_bits    = stop2 + 1; rx_c.stop_bits   = stop2 + 1;
    tx_c.parity = (par == 1) ? PAR_EVEN : (par == 2) ? PAR_ODD : PAR_NONE;
    rx_c.parity = tx_c.parity;
  endtask

  task tx_byte(bit [7:0] b);
    bit [31:0] s;
    do ur(env_h.regs.STATUS, s); while (s[1]);
    uw(env_h.regs.DATA, b);
  endtask

  task rx_frame(bit [7:0] d, bit bad_par = 0, bit bad_stop = 0, int unsigned idle = 1, int unsigned glitch = 0);
    ua_frame_seq f = ua_frame_seq::type_id::create("f");
    f.d = d; f.bad_par = bad_par; f.bad_stop = bad_stop; f.idle = idle; f.glitch = glitch;
    f.start(env_h.rx_agt.sequencer);
  endtask

  task read_all_rx();
    bit [31:0] s, d;
    ur(env_h.regs.STATUS, s);
    while (!s[2]) begin
      ur(env_h.regs.DATA, d);
      ur(env_h.regs.STATUS, s);
    end
  endtask

  task wait_reset();
    @(posedge apb_c.vif.PCLK iff apb_c.vif.PRESETn === 1'b1);
    repeat (2) @(posedge apb_c.vif.PCLK);
  endtask

  // R2, R3, R1: reset values, bit bash of CTRL, BAUD, IER, upper bits read 0, PSLVERR above 0x14
  task do_reg();
    uvm_reg_hw_reset_seq   rst_seq = uvm_reg_hw_reset_seq::type_id::create("rst_seq");
    uvm_reg_bit_bash_seq   bash    = uvm_reg_bit_bash_seq::type_id::create("bash");
    bit [31:0]             d;
    bit                    e;
    int unsigned           b;
    bit [31:0]             unmapped[2] = '{32'h18, 32'h1C};

    b = errs_all();
    rst_seq.model = env_h.regs;
    rst_seq.start(null);
    checkpoint("R2: reset values of STATUS, CTRL, BAUD, IER, ISR (uvm_reg_hw_reset_seq)", b);

    b = errs_all();
    bash.model = env_h.regs;
    bash.start(null);
    uw(env_h.regs.CTRL, 32'hFFFF_FFFF); ur(env_h.regs.CTRL, d);
    uw(env_h.regs.BAUD, 32'hFFFF_FFFF); ur(env_h.regs.BAUD, d);
    uw(env_h.regs.IER,  32'hFFFF_FFFF); ur(env_h.regs.IER, d);
    uw(env_h.regs.IER, 0);
    uw(env_h.regs.STATUS, 32'hFFFF_FFFF); ur(env_h.regs.STATUS, d);
    uw(env_h.regs.ISR, 32'h0000_0003);    ur(env_h.regs.ISR, d);
    set_format(8, 0, 0, 16, 0, 0);
    checkpoint("R3: bit bash of CTRL, BAUD, IER, upper bits read 0, writes to STATUS and ISR[1:0] ignored", b);

    b = errs_all();
    foreach (unmapped[i]) begin
      bit [31:0] a = unmapped[i];
      apb_raw(a, 1, e);
      apb_raw(a, 0, e);
    end
    ur(env_h.regs.CTRL, d);
    checkpoint("R1: PSLVERR on 0x18 and 0x1C, no PSLVERR on the six registers", b);
  endtask

  // R4, R5, R13: every frame format on tx, three baud values, tx_en
  task do_tx();
    bit [31:0]   s;
    int unsigned b;
    int unsigned bauds[3] = '{4, 37, 300};

    b = errs_all();
    for (int nb = 5; nb <= 8; nb++)
      for (int par = 0; par <= 2; par++)
        for (int st = 0; st <= 1; st++) begin
          set_format(nb, par, st, 8, 1, 0);
          tx_byte(8'h00); tx_byte(8'hFF); tx_byte($urandom); tx_byte($urandom);
        end
    wait_tx_idle();
    checkpoint("R4: 24 frame formats on tx at 8 clocks per bit, 4 bytes each", b);

    b = errs_all();
    foreach (bauds[i]) begin
      int unsigned bd = bauds[i];
      set_format(8, 1, 0, bd, 1, 0);
      repeat (3) tx_byte($urandom);
    end
    wait_tx_idle();
    checkpoint("R4: baud 4, 37 and 300 clocks per bit", b);

    b = errs_all();
    set_format(8, 2, 1, 8, 0, 0);
    tx_byte(8'h3C); tx_byte(8'hC3); tx_byte(8'h5A);
    repeat (400) @(posedge apb_c.vif.PCLK);
    ur(env_h.regs.STATUS, s);
    if (s[4]) `uvm_error(get_name(), "R5: transmitter busy with tx_en 0")
    uw(env_h.regs.CTRL, {1'b1, 2'd2, 2'd3, 1'b0, 1'b1});
    wait_tx_idle();
    uw(env_h.regs.DATA, 8'h81);
    do ur(env_h.regs.STATUS, s); while (!s[4]);
    uw(env_h.regs.CTRL, {1'b1, 2'd2, 2'd3, 1'b0, 1'b0});
    repeat (8 * 13) @(posedge apb_c.vif.PCLK);
    ur(env_h.regs.STATUS, s);
    if (s[4]) `uvm_error(get_name(), "R5: frame not finished after tx_en was cleared")
    checkpoint("R5: bytes wait with tx_en 0, a frame in progress ends after tx_en is cleared", b);
  endtask

  // R7, R10, R14: every frame format on rx, three baud values, RX FIFO full, rx_en
  task do_rx();
    bit [31:0]   s, d;
    int unsigned b;
    int unsigned bauds[3] = '{4, 37, 300};

    b = errs_all();
    for (int nb = 5; nb <= 8; nb++)
      for (int par = 0; par <= 2; par++)
        for (int st = 0; st <= 1; st++) begin
          set_format(nb, par, st, 8, 0, 1);
          rx_frame(8'h00); rx_frame(8'hFF); rx_frame($urandom);
          read_all_rx();
        end
    checkpoint("R7, R10: 24 frame formats on rx at 8 clocks per bit, 3 frames each", b);

    b = errs_all();
    foreach (bauds[i]) begin
      int unsigned bd = bauds[i];
      set_format(7, 2, 0, bd, 0, 1);
      repeat (3) rx_frame($urandom, 0, 0, 0);   // back to back, no idle bit
      read_all_rx();
    end
    checkpoint("R7: baud 4, 37 and 300, frames back to back", b);

    b = errs_all();
    set_format(8, 0, 0, 8, 0, 1);
    for (int i = 0; i < 8; i++) rx_frame(8'h10 + i);
    ur(env_h.regs.STATUS, s);
    ur(env_h.regs.ISR, s);
    read_all_rx();
    ur(env_h.regs.DATA, d);
    set_format(8, 0, 0, 8, 0, 0);
    rx_frame(8'hEE);
    ur(env_h.regs.STATUS, s);
    checkpoint("R10, R14: RX FIFO full after 8 frames, read when empty gives 0, rx_en 0 ignores a frame", b);
  endtask

  // R6, R8, R9, R11, R12: error flags, write 1 to clear, interrupt
  task do_err();
    bit [31:0]   s;
    int unsigned b;

    b = errs_all();
    set_format(8, 1, 0, 8, 0, 1);
    uw(env_h.regs.IER, 6'b00_0100);
    rx_frame(8'hA5, 1, 0, 2);
    ur(env_h.regs.ISR, s);
    rx_frame(8'h5A, 0, 1, 2);
    ur(env_h.regs.ISR, s);
    checkpoint("R8, R12: parity error and frame error set ISR, irq follows IER", b);

    b = errs_all();
    uw(env_h.regs.ISR, 6'b00_0100);   // clear parity_err only
    ur(env_h.regs.ISR, s);
    uw(env_h.regs.IER, 6'b00_1000);
    ur(env_h.regs.ISR, s);
    uw(env_h.regs.ISR, 6'b11_1111);
    ur(env_h.regs.ISR, s);
    read_all_rx();
    checkpoint("R11: write 1 clears only that bit, frame_err stays and keeps irq high", b);

    b = errs_all();
    uw(env_h.regs.IER, 6'b01_0001);
    for (int i = 0; i < 9; i++) rx_frame(8'h30 + i);
    ur(env_h.regs.ISR, s);
    read_all_rx();
    ur(env_h.regs.ISR, s);
    uw(env_h.regs.ISR, 6'b01_0000);
    ur(env_h.regs.ISR, s);
    checkpoint("R9, R12: ninth frame with the RX FIFO full sets rx_overrun and is dropped", b);

    b = errs_all();
    set_format(6, 2, 1, 8, 0, 0);
    uw(env_h.regs.IER, 6'b10_0010);
    ur(env_h.regs.ISR, s);
    for (int i = 0; i < 9; i++) uw(env_h.regs.DATA, 8'h40 + i);
    ur(env_h.regs.STATUS, s);
    ur(env_h.regs.ISR, s);
    uw(env_h.regs.ISR, 6'b10_0000);
    uw(env_h.regs.CTRL, {1'b1, 2'd2, 2'd1, 1'b0, 1'b1});
    wait_tx_idle();
    ur(env_h.regs.ISR, s);
    uw(env_h.regs.IER, 0);
    checkpoint("R6, R12: ninth DATA write with the TX FIFO full sets tx_ovf and is dropped, 8 frames sent", b);
  endtask

  // R7: a low pulse shorter than half a bit is not a start bit
  task do_glitch();
    bit [31:0]   s;
    int unsigned b;

    b = errs_all();
    set_format(8, 1, 0, 16, 0, 1);
    for (int g = 1; g <= 7; g++) rx_frame($urandom, 0, 0, 1, g);
    ur(env_h.regs.ISR, s);
    read_all_rx();
    ur(env_h.regs.ISR, s);
    checkpoint("R7: low pulses of 1 to 7 clocks (16 clocks per bit) before a frame are ignored", b);
  endtask

  // One frame with a parity and a stop bit error, ISR cleared wr_n clocks after its start bit (0: not cleared).
  // set_at is the clock edge where the flags are set, clr_at the edge of the ISR write, both counted from the start bit.
  task race(int wr_n, output int set_at, output int clr_at);
    virtual apb_if v = apb_c.vif;
    set_at = 0; clr_at = 0;
    fork
      rx_frame(8'h5A, 1, 1, 3);
      begin
        @(negedge rx_c.vif.line);
        fork
          for (int n = 1; n <= 190; n++) begin
            @(posedge v.PCLK);
            if (ua_vif.irq && set_at == 0)               set_at = n - 1;
            if (v.PSEL && v.PENABLE && clr_at == 0)      clr_at = n;
          end
          if (wr_n > 0) begin
            repeat (wr_n) @(posedge v.PCLK);
            uw(env_h.regs.ISR, 6'b00_1100);
          end
        join
      end
    join
  endtask

  // R11: an event in the same clock as the clear wins
  task do_race();
    bit [31:0]   s;
    int unsigned b;
    int          ev, set_at, clr_at, n_same;

    b = errs_all();
    set_format(8, 1, 0, 16, 0, 1);
    uw(env_h.regs.IER, 6'b00_1100);
    race(0, ev, clr_at);
    for (int w = ev - 8; w <= ev + 2; w++) begin
      uw(env_h.regs.ISR, 6'b00_1100);
      read_all_rx();
      race(w, set_at, clr_at);
      if (clr_at == ev) n_same++;
      if (ua_vif.irq !== (clr_at <= ev))
        `uvm_error(get_name(), $sformatf("R11: flags set at clock %0d, cleared at clock %0d: irq EXPECTED %0b ACTUAL %0b", ev, clr_at, clr_at <= ev, ua_vif.irq))
      if (clr_at <= ev) ur(env_h.regs.ISR, s);
    end
    if (n_same == 0) `uvm_error(get_name(), "R11: no clear hit the clock of the event")
    uw(env_h.regs.ISR, 6'b00_1100);
    uw(env_h.regs.IER, 0);
    read_all_rx();
    checkpoint("R11: ISR clear from 8 clocks before to 2 after a new error, the event wins in the same clock", b);
  endtask

  // R2: reset during a frame on tx and on rx, with bytes in both FIFOs and a flag set
  task do_rst();
    bit [31:0]   s;
    int unsigned b;

    b = errs_all();
    for (int k = 0; k < 5; k++) begin
      set_format(8, 1, 0, 16, 1, 1);
      uw(env_h.regs.IER, 6'b11_1101);
      rx_frame($urandom, 1);
      repeat (3) tx_byte($urandom);
      fork
        rx_frame($urandom);
        begin
          repeat (20 + 35 * k) @(posedge apb_c.vif.PCLK);
          ua_vif.do_reset(3);
          env_h.regs.reset();
        end
      join
      repeat (12 * 16) @(posedge apb_c.vif.PCLK);   // the monitors finish the cut frames
      ur(env_h.regs.STATUS, s);
      if (s != 32'h05) `uvm_error(get_name(), $sformatf("R2: STATUS after the reset EXPECTED 0x05 ACTUAL 0x%0h", s))
      ur(env_h.regs.CTRL, s);   ur(env_h.regs.BAUD, s);
      ur(env_h.regs.IER, s);    ur(env_h.regs.ISR, s);  ur(env_h.regs.DATA, s);
      set_format(8, 2, 0, 16, 1, 1);
      tx_byte($urandom);
      rx_frame($urandom);
      read_all_rx();
      ur(env_h.regs.ISR, s);
      wait_tx_idle();
    end
    checkpoint("R2: reset during a tx and an rx frame, reset values, then normal frames", b);
  endtask

  // random formats and a random mix of operations on both directions
  task do_rand(int unsigned n);
    bit [31:0]   d;
    int unsigned b;

    b = errs_all();
    for (int k = 0; k < n; k++) begin
      if (k % 25 == 0)
        set_format($urandom_range(8, 5), $urandom_range(3), $urandom_range(1), $urandom_range(40, 4), 1, 1);
      randcase
        4: tx_byte($urandom);
        4: rx_frame($urandom, $urandom_range(9) == 0, $urandom_range(9) == 0, $urandom_range(2, 1));
        3: ur(env_h.regs.DATA, d);
        1: ur(env_h.regs.STATUS, d);
        1: ur(env_h.regs.ISR, d);
        1: uw(env_h.regs.IER, $urandom);
        1: uw(env_h.regs.ISR, $urandom);
      endcase
    end
    wait_tx_idle();
    read_all_rx();
    ur(env_h.regs.ISR, d);
    checkpoint($sformatf("%0d random operations, new random format and baud every 25", n), b);
  endtask

endclass
