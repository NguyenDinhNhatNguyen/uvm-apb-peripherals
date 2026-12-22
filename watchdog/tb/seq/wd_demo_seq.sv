// Directed tests for the rules of docs/spec.md (small timeouts, so that the watchdog expires often), then random operations.
class wd_demo_seq extends uvm_sequence #(wd_tlm);

  `uvm_object_utils(wd_demo_seq)

  localparam bit [2:0] CTRL = 0, TIMEOUT = 1, KICK = 2, COUNT = 3, STATUS = 4;
  localparam bit [31:0] GOOD = 32'hA5;

  int unsigned num_rand = 300;

  function new(string name = "wd_demo_seq");
    super.new(name);
  endfunction

  task op(wd_op_e o, bit [2:0] off = 0, bit [31:0] data = 0, int unsigned n = 0);
    wd_tlm req = wd_tlm::type_id::create("req");
    start_item(req);
    req.op = o; req.off = off; req.data = data; req.wait_n = n;
    finish_item(req);
  endtask

  task wr(bit [2:0] off, bit [31:0] d);   op(OP_WR, off, d);        endtask
  task rd(bit [2:0] off);                 op(OP_RD, off);           endtask
  task idle(int unsigned n);              op(OP_WAIT, 0, 0, n);     endtask

  // APB transfers with no idle clock in between, the first one follows the last access
  task b2b(wd_op_e o, bit [2:0] off, bit [31:0] d = 0);
    wd_tlm req = wd_tlm::type_id::create("req");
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
    bit [31:0] keys[6] = '{32'h00, 32'hA4, 32'h5A, 32'hFF, 32'h12345600, 32'hFFFFFFA4};

    idle(3);
    // D-1: reset values
    for (int r = 0; r < 5; r++) rd(r);

    // D-2: registers store the low bits, COUNT is read only
    wr(CTRL, 32'hFFFFFFFE);    rd(CTRL);                  // EN = 0
    wr(TIMEOUT, 32'hFFFFFFFF); rd(TIMEOUT);
    wr(COUNT, 32'hFFFFFFFF);   rd(COUNT);                 // no effect
    wr(TIMEOUT, 32'h0);

    // D-3: expiry without kicks, period TIMEOUT + 1
    wr(TIMEOUT, 6);
    wr(CTRL, 32'h1);                                       // enabling loads COUNT
    rd(COUNT);
    repeat (16) begin rd(COUNT); idle(1); end
    rd(STATUS);
    // D-8: write 0 does nothing, write 1 clears FIRED
    wr(STATUS, 32'h0);  rd(STATUS);
    wr(STATUS, 32'h1);  rd(STATUS);
    wr(CTRL, 32'h0);

    // D-4: kicks at intervals shorter than the timeout keep the watchdog quiet, then stop kicking
    wr(TIMEOUT, 12);
    wr(CTRL, 32'h1);
    repeat (6) begin idle(2); wr(KICK, GOOD); rd(COUNT); end
    idle(30);
    rd(STATUS); wr(STATUS, 32'h1);

    // D-5: a kick in the same clock as the expiry wins (TIMEOUT 3, kicks spaced 3 + d clocks)
    wr(TIMEOUT, 3);
    for (int d = 0; d < 10; d++) begin
      repeat (6) begin idle(d); wr(KICK, GOOD); end
      rd(STATUS); wr(STATUS, 32'h3);
    end
    wr(CTRL, 32'h0);

    // D-6: wrong keys with EN on and off
    wr(TIMEOUT, 15);
    wr(CTRL, 32'h1);
    foreach (keys[i]) begin wr(KICK, keys[i]); rd(COUNT); rd(STATUS); end
    wr(STATUS, 32'h3); rd(STATUS);
    wr(CTRL, 32'h0);
    foreach (keys[i]) begin wr(KICK, keys[i]); rd(STATUS); end
    wr(STATUS, 32'h2); rd(STATUS);                        // clear BAD_KEY only
    wr(STATUS, 32'h1); rd(STATUS);

    // D-7: disabled watchdog does not count and ignores kicks
    wr(TIMEOUT, 9); wr(CTRL, 32'h1); idle(3); wr(CTRL, 32'h0);
    rd(COUNT); idle(12); rd(COUNT);
    wr(KICK, GOOD); rd(COUNT);

    // D-9: unmapped offsets
    for (int o = 5; o < 8; o++) begin wr(o, 32'hFFFFFFFF); rd(o); end
    rd(CTRL); rd(TIMEOUT);                                 // unchanged by the unmapped writes

    // D-10: random operations with small values
    repeat (num_rand) begin
      int unsigned k = $urandom_range(99);
      if (k < 22)       rd($urandom_range(7));
      else if (k < 30)  wr(TIMEOUT, $urandom_range(1, 10));
      else if (k < 42)  wr(CTRL, $urandom);
      else if (k < 56)  wr(KICK, ($urandom_range(2) == 0) ? ($urandom | 32'hA5) & 32'hFFFFFFA5 | 32'hA5 : $urandom);
      else if (k < 62)  wr(STATUS, $urandom);
      else if (k < 66)  wr(COUNT, $urandom);
      else if (k < 70)  wr($urandom_range(5, 7), $urandom);
      else              idle($urandom_range(1, 8));
    end
    idle(6);
    cp_log("whole sequence");
    // D-11: back-to-back APB transfers, kicks with no idle clock in between
    wr(CTRL, 32'h0); wr(STATUS, 32'h3);
    wr(TIMEOUT, 5);
    b2b(OP_WR, CTRL, 32'h1); b2b(OP_RD, TIMEOUT); b2b(OP_RD, CTRL);
    repeat (8) begin b2b(OP_WR, KICK, GOOD); b2b(OP_RD, COUNT); end
    b2b(OP_WR, KICK, 32'h00); b2b(OP_RD, STATUS); b2b(OP_WR, STATUS, 32'h3); b2b(OP_RD, STATUS);
    wr(CTRL, 32'h0); idle(2);
    cp_log("D-11: back-to-back APB transfers");
    // O1: reset while the watchdog runs with both flags set, then the same configuration again
    for (int k = 0; k < 2; k++) begin
      wr(CTRL, 32'h0); wr(TIMEOUT, 6); wr(CTRL, 32'h1); wr(KICK, 32'h00); idle(12); rd(STATUS);
      if (k == 0) begin op(OP_RESET); for (int r = 0; r < 5; r++) rd(r); idle(12); end
    end
    wr(CTRL, 32'h0); wr(STATUS, 32'h3); idle(4);
    cp_log("O1: reset while the watchdog runs with both flags set, then the same configuration again");
  endtask

endclass
