// Directed tests for the rules of docs/spec.md (small values, so that the timer expires often), then random operations.
class tm_demo_seq extends uvm_sequence #(tm_tlm);

  `uvm_object_utils(tm_demo_seq)

  localparam bit [2:0] LOAD = 0, CTRL = 1, COUNT = 2, STATUS = 3, PERIOD = 4, DUTY = 5;
  localparam bit [31:0] EN = 32'h1, IRQ_EN = 32'h2, PWM_EN = 32'h4, ONESHOT = 32'h8;

  int unsigned num_rand = 300;

  function new(string name = "tm_demo_seq");
    super.new(name);
  endfunction

  task op(tm_op_e o, bit [2:0] off = 0, bit [31:0] data = 0, int unsigned n = 0);
    tm_tlm req = tm_tlm::type_id::create("req");
    start_item(req);
    req.op = o; req.off = off; req.data = data; req.wait_n = n;
    finish_item(req);
  endtask

  task wr(bit [2:0] off, bit [31:0] d);   op(OP_WR, off, d);        endtask
  task rd(bit [2:0] off);                 op(OP_RD, off);           endtask
  task idle(int unsigned n);              op(OP_WAIT, 0, 0, n);     endtask

  // APB transfers with no idle clock in between, the first one follows the last access
  task b2b(tm_op_e o, bit [2:0] off, bit [31:0] d = 0);
    tm_tlm req = tm_tlm::type_id::create("req");
    start_item(req);
    req.op = o; req.off = off; req.data = d; req.b2b = 1;
    finish_item(req);
  endtask

  int unsigned cp_n, cp_err;

  // [CHECKPOINT] line for the phase that just ended: PASS when no UVM_ERROR was reported during it.
  // The scoreboard can report an error a few clocks after the stimulus, so it may land in the next phase.
  function void cp_log(string what);
    uvm_report_server rs = uvm_report_server::get_server();
    int unsigned      e  = rs.get_severity_count(UVM_ERROR);
    cp_n++;
    `uvm_info("CHECKPOINT", $sformatf("%0d. %s ... %s", cp_n, what, e == cp_err ? "PASS" : "FAIL"), UVM_NONE)
    cp_err = e;
  endfunction

  task body;
    bit [31:0] per[7] = '{10, 10, 10, 10, 1, 7, 2};
    bit [31:0] dut[7] = '{0, 3, 10, 15, 1, 4, 1};

    idle(3);
    // W1: reset values
    for (int r = 0; r < 6; r++) rd(r);

    cp_log("W1: reset values");
    // W2: registers store the low bits, COUNT is read only
    wr(LOAD, 32'hFFFFFFFF);   rd(LOAD);
    wr(CTRL, 32'hFFFFFFF0);   rd(CTRL);                  // upper bits 1, EN = 0
    wr(CTRL, 32'h0);
    wr(PERIOD, 32'hFFFFFFFF); rd(PERIOD);
    wr(DUTY, 32'hFFFFFFFF);   rd(DUTY);
    wr(COUNT, 32'hFFFFFFFF);  rd(COUNT);                 // no effect
    wr(LOAD, 32'h0); wr(PERIOD, 32'h1); wr(DUTY, 32'h0);

    cp_log("W2: registers store the low bits, COUNT is read only");
    // W3: periodic timer, COUNT read at many times
    wr(LOAD, 6);
    wr(CTRL, EN | IRQ_EN);
    repeat (12) begin rd(COUNT); idle(1); end
    rd(STATUS);
    cp_log("W3: periodic timer, COUNT read at many times");
    // W8: irq follows EXPIRED & IRQ_EN
    wr(CTRL, EN);                                         // IRQ_EN off, EXPIRED stays
    idle(10); rd(STATUS);
    wr(CTRL, EN | IRQ_EN);
    cp_log("W8: irq follows EXPIRED & IRQ_EN");
    // W6: write 0 does nothing, write 1 clears
    wr(STATUS, 32'h0);  rd(STATUS);
    wr(STATUS, 32'h1);  rd(STATUS);
    cp_log("W6: write 0 does nothing, write 1 clears");
    // W5: disable stops the counter, enable loads it again
    wr(CTRL, 32'h0);
    idle(4); rd(COUNT);
    wr(CTRL, EN | IRQ_EN); rd(COUNT); idle(3); rd(COUNT);
    wr(CTRL, 32'h0); wr(STATUS, 32'h1);

    cp_log("W5: disable stops the counter, enable loads it again");
    // W4: one-shot
    wr(LOAD, 4);
    wr(CTRL, EN | IRQ_EN | ONESHOT);
    idle(12); rd(CTRL); rd(COUNT); rd(STATUS);
    wr(STATUS, 32'h1); rd(STATUS);
    wr(CTRL, 32'h0);

    cp_log("W4: one-shot");
    // W7: a clear in the same clock as a new expiry (LOAD 3, clear writes at 8 offsets from the expiry)
    wr(LOAD, 3);
    wr(CTRL, EN | IRQ_EN);
    for (int d = 0; d < 8; d++) begin
      idle(d);
      wr(STATUS, 32'h1);
      rd(STATUS);
    end
    wr(CTRL, 32'h0); wr(STATUS, 32'h1);

    cp_log("W7: a clear in the same clock as a new expiry (LOAD 3, clear writes at 8 offsets from the expiry)");
    // W9, W10: PWM configurations
    foreach (per[i]) begin
      wr(PERIOD, per[i]); wr(DUTY, dut[i]);
      wr(CTRL, PWM_EN);
      idle(3 * per[i] + 4);
      wr(CTRL, 32'h0);
      idle(2);
    end
    // change DUTY and PERIOD while the PWM runs, then stop it
    wr(PERIOD, 8); wr(DUTY, 2); wr(CTRL, PWM_EN);
    idle(20);  wr(DUTY, 5);
    idle(20);  wr(PERIOD, 5);
    idle(20);  wr(CTRL, 32'h0);  idle(6);
    // timer and PWM together
    wr(LOAD, 5); wr(PERIOD, 6); wr(DUTY, 2);
    wr(CTRL, EN | IRQ_EN | PWM_EN);
    idle(40); rd(STATUS); wr(STATUS, 32'h1);
    wr(CTRL, 32'h0); wr(STATUS, 32'h1);

    cp_log("W9, W10: PWM configurations");
    // W11: unmapped offsets
    for (int o = 6; o < 8; o++) begin wr(o, 32'hFFFFFFFF); rd(o); end
    rd(LOAD); rd(CTRL); rd(PERIOD); rd(DUTY);             // unchanged by the unmapped writes

    cp_log("W11: unmapped offsets");
    // W12: random operations with small values
    repeat (num_rand) begin
      int unsigned k = $urandom_range(99);
      if (k < 22)       rd($urandom_range(7));
      else if (k < 30)  wr(LOAD, $urandom_range(1, 12));
      else if (k < 42)  wr(CTRL, $urandom_range(15));
      else if (k < 50)  wr(STATUS, $urandom);
      else if (k < 57)  wr(PERIOD, $urandom_range(1, 10));
      else if (k < 64)  wr(DUTY, $urandom_range(0, 12));
      else if (k < 68)  wr($urandom_range(6, 7), $urandom);
      else if (k < 71)  wr(COUNT, $urandom);
      else              idle($urandom_range(1, 8));
    end
    idle(6);
    cp_log("W12: random operations with small values");
    // W13: LOAD 0, the timer expires in every clock (T4, T5: the period is LOAD + 1)
    wr(CTRL, 32'h0); wr(STATUS, 32'h1); wr(LOAD, 0);
    wr(CTRL, EN | IRQ_EN); idle(3); rd(COUNT); rd(STATUS); wr(STATUS, 32'h1); rd(STATUS);
    wr(CTRL, 32'h0); wr(STATUS, 32'h1);
    wr(CTRL, EN | IRQ_EN | ONESHOT); idle(3); rd(CTRL); rd(STATUS);
    wr(CTRL, 32'h0); wr(STATUS, 32'h1); rd(STATUS);
    cp_log("W13: LOAD 0, periodic and one-shot");
    // W14: back-to-back APB transfers, also while the timer runs
    wr(LOAD, 3);
    b2b(OP_WR, PERIOD, 6); b2b(OP_WR, DUTY, 2); b2b(OP_WR, CTRL, EN | IRQ_EN | PWM_EN);
    b2b(OP_RD, LOAD); b2b(OP_RD, PERIOD); b2b(OP_RD, DUTY); b2b(OP_RD, CTRL);
    repeat (10) begin b2b(OP_RD, COUNT); b2b(OP_WR, STATUS, 1); b2b(OP_RD, STATUS); end
    cp_log("W14: back-to-back APB transfers, also while the timer runs");
    // O1: reset while the timer and the PWM run, then the same configuration again
    for (int k = 0; k < 2; k++) begin
      wr(CTRL, 32'h0); wr(LOAD, 6); wr(PERIOD, 5); wr(DUTY, 2); wr(CTRL, EN | IRQ_EN | PWM_EN); idle(15); rd(STATUS);
      if (k == 0) begin op(OP_RESET); for (int r = 0; r < 6; r++) rd(r); idle(10); end
    end
    wr(CTRL, 32'h0); wr(STATUS, 32'h1); idle(4);
    cp_log("O1: reset while the timer and the PWM run, then the same configuration again");
  endtask

endclass
