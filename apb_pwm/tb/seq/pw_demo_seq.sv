// Directed tests for the rules of docs/spec.md (registers, period, duty, polarity, shadowing, enable, unmapped
// offsets), then random operations.
class pw_demo_seq extends uvm_sequence #(pw_tlm);

  `uvm_object_utils(pw_demo_seq)

  localparam bit [2:0] CTRL = 0, PER = 1, D0 = 2, D1 = 3, D2 = 4, D3 = 5;

  int unsigned num_rand = 400;

  function new(string name = "pw_demo_seq");
    super.new(name);
  endfunction

  task op(pw_op_e o, bit [2:0] off = 0, bit [31:0] data = 0, int unsigned n = 0);
    pw_tlm req = pw_tlm::type_id::create("req");
    start_item(req);
    req.op = o; req.off = off; req.data = data; req.wait_n = n;
    finish_item(req);
  endtask

  task wr(bit [2:0] off, bit [31:0] d);   op(OP_WR, off, d);   endtask
  task rd(bit [2:0] off);                 op(OP_RD, off);      endtask
  task idle(int unsigned n);              op(OP_WAIT, 0, 0, n); endtask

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
    idle(3);
    // P1: reset values
    for (int r = 0; r < 8; r++) rd(r);

    cp_log("P1: reset values");
    // P2: write and read back, bits above the register width
    wr(CTRL, 32'hFFFF_FFFF); rd(CTRL); wr(CTRL, 0);
    wr(PER, 32'hFFFF_FFFF);  rd(PER);
    wr(D0, 32'hFFFF_A5A5); rd(D0); wr(D1, 32'h0001_5A5A); rd(D1); wr(D2, 32'h1234); rd(D2); wr(D3, 32'h8001); rd(D3);
    wr(PER, 0); wr(D0, 0); wr(D1, 0); wr(D2, 0); wr(D3, 0);
    for (int r = 0; r < 6; r++) rd(r);

    cp_log("P2: write and read back, bits above the register width");
    // P3: period 7 (8 clocks), duties 0, 1, 3, 7, 8, 20
    wr(PER, 7); wr(D0, 0); wr(D1, 1); wr(D2, 3); wr(D3, 7); wr(CTRL, 1); idle(26);
    wr(D0, 8); wr(D1, 20); wr(D2, 7); wr(D3, 0); idle(26);
    wr(D0, 1); wr(D1, 2); wr(D2, 4); wr(D3, 6); idle(20);

    cp_log("P3: period 7 (8 clocks), duties 0, 1, 3, 7, 8, 20");
    // P4: polarity, alone and together, enabled and disabled
    for (int c = 0; c < 4; c++) begin wr(CTRL, 1 | (1 << (1 + c))); idle(10); end
    wr(CTRL, 5'h1F); idle(12); wr(CTRL, 5'h1E); idle(5); rd(CTRL); wr(CTRL, 5'h0A); idle(5); wr(CTRL, 5'h01); idle(9);

    cp_log("P4: polarity, alone and together, enabled and disabled");
    // P5: change the duty and the period in the middle of a cycle
    wr(PER, 9); idle(1); wr(D0, 5); idle(4); wr(D1, 9); wr(D2, 10); idle(25);
    wr(PER, 3); idle(3); wr(PER, 12); idle(2); wr(PER, 4); idle(14);
    for (int k = 0; k < 6; k++) begin wr(D3, k); idle(k); rd(D3); end
    idle(10);

    cp_log("P5: change the duty and the period in the middle of a cycle");
    // P6: disable in the middle of a cycle, change registers, enable again
    idle(2); wr(CTRL, 0); idle(3); wr(PER, 5); wr(D0, 2); wr(D1, 3); wr(D2, 5); wr(D3, 6); idle(2); wr(CTRL, 1); idle(20);
    wr(CTRL, 0); wr(CTRL, 1); idle(8); wr(CTRL, 0); idle(1); wr(CTRL, 1); idle(8);
    wr(CTRL, 1); wr(PER, 2); wr(D0, 1); idle(10);

    cp_log("P6: disable in the middle of a cycle, change registers, enable again");
    // P7: period 0 and period 1
    wr(CTRL, 0); idle(2); wr(PER, 0); wr(D0, 0); wr(D1, 1); wr(D2, 2); wr(D3, 0); idle(1); wr(CTRL, 1); idle(8);
    wr(PER, 1); wr(D0, 1); wr(D1, 2); wr(D2, 0); wr(D3, 1); idle(10);
    wr(PER, 4); wr(D0, 4); wr(D1, 5); wr(D2, 3); wr(D3, 0); idle(14);
    wr(PER, 9); wr(D0, 9); wr(D1, 10); wr(D2, 6); wr(D3, 1); idle(24);

    cp_log("P7: period 0 and period 1");
    // P8: unmapped offsets
    wr(6, 32'h1234); rd(6); wr(7, 32'h1); rd(7); rd(CTRL); rd(PER);

    cp_log("P8: unmapped offsets");
    // P9: random operations
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99);
      if (r < 10)      wr(CTRL, $urandom_range(1) ? ($urandom | 1) : $urandom);
      else if (r < 20) wr(PER, $urandom_range(9));
      else if (r < 45) wr($urandom_range(2, 5), ($urandom_range(3) == 0) ? $urandom_range(20) : $urandom_range(10));
      else if (r < 60) rd($urandom_range(7));
      else if (r < 65) wr($urandom_range(6, 7), $urandom);
      else             idle($urandom_range(1, 12));
    end
    idle(15);
    cp_log("P9: random operations");
    // O1: reset in the middle of a PWM cycle, then the same configuration again
    for (int k = 0; k < 2; k++) begin
      wr(PER, 7); wr(D0, 1); wr(D1, 4); wr(D2, 7); wr(D3, 8); wr(CTRL, k ? 5'h01 : 5'h1F); idle(13);
      if (k == 0) begin op(OP_RESET); for (int r = 0; r < 6; r++) rd(r); idle(10); end
    end
    idle(10);
    cp_log("O1: reset in the middle of a PWM cycle, then the same configuration again");
  endtask

endclass
