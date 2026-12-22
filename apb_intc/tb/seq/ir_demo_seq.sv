// Directed tests for the rules of docs/spec.md (registers, level and edge sources, mask, priority, clear,
// unmapped offsets), then random operations.
class ir_demo_seq extends uvm_sequence #(ir_tlm);

  `uvm_object_utils(ir_demo_seq)

  localparam bit [2:0] RAW = 0, MASK = 1, PEND = 2, CLEAR = 3, EDGE = 4, ID = 5;

  int unsigned num_rand = 300;

  function new(string name = "ir_demo_seq");
    super.new(name);
  endfunction

  task op(ir_op_e o, bit [2:0] off = 0, bit [31:0] data = 0, int unsigned n = 0, bit us = 0, bit [7:0] sv = 0);
    ir_tlm req = ir_tlm::type_id::create("req");
    start_item(req);
    req.op = o; req.off = off; req.data = data; req.wait_n = n; req.use_src = us; req.src = sv;
    finish_item(req);
  endtask

  task wr(bit [2:0] off, bit [31:0] d, bit us = 0, bit [7:0] sv = 0);   op(OP_WR, off, d, 0, us, sv);   endtask
  task rd(bit [2:0] off, bit us = 0, bit [7:0] sv = 0);                 op(OP_RD, off, 0, 0, us, sv);   endtask
  task idle(int unsigned n);                                            op(OP_WAIT, 0, 0, n);           endtask
  task src(bit [7:0] v);                                                op(OP_SRC, 0, 0, 0, 0, v);      endtask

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
    // I1: reset values
    for (int r = 0; r < 6; r++) rd(r);

    cp_log("I1: reset values");
    // I2: registers store 8 bits, read only and write only registers, unmapped offsets
    wr(MASK, 32'hFFFFFF5A);  rd(MASK);
    wr(EDGE, 32'hFFFFFFA5);  rd(EDGE);
    wr(MASK, 0); wr(EDGE, 0);
    rd(CLEAR);
    wr(RAW, 32'hFF); wr(PEND, 32'hFF); wr(ID, 32'hFF);
    rd(RAW); rd(PEND); rd(ID); rd(MASK); rd(EDGE);
    wr(6, 32'h1234); rd(6); wr(7, 32'h1); rd(7);
    rd(MASK); rd(EDGE);

    cp_log("I2: registers store 8 bits, read only and write only registers, unmapped offsets");
    // I3: level sources
    wr(MASK, 32'hFF);
    src(8'h01); rd(RAW); rd(PEND); rd(ID); src(8'h00); rd(RAW); rd(ID);
    src(8'h80); rd(ID); src(8'hFF); rd(PEND); rd(ID); src(8'h00);
    wr(MASK, 32'h00); src(8'hFF); rd(RAW); rd(PEND); rd(ID); idle(2);      // masked: raw high, no irq
    wr(MASK, 32'h0F); rd(PEND); rd(ID); wr(MASK, 32'hF0); rd(PEND); rd(ID); src(8'h00);

    cp_log("I3: level sources");
    // I4: edge sources, latch and clear
    wr(MASK, 32'hFF); wr(EDGE, 32'hFF);
    src(8'h04); src(8'h00); idle(1); rd(RAW); rd(PEND); rd(ID);           // a one clock pulse is latched
    wr(CLEAR, 32'h00); rd(RAW);                                           // writing 0 does nothing
    wr(CLEAR, 32'h02); rd(RAW);                                           // clearing a bit that is not set
    wr(CLEAR, 32'h04); rd(RAW); rd(ID);                                   // clear
    src(8'hFF); idle(2); rd(RAW); src(8'h00); idle(1); rd(RAW); rd(PEND); // level stays high, latch stays
    wr(CLEAR, 32'hFF); rd(RAW);
    src(8'h01); wr(CLEAR, 32'h01, 1, 8'h00); rd(RAW);                     // the latch is set, clear in the same clock as the fall
    wr(CLEAR, 32'h01); src(8'h00); idle(1);
    wr(CLEAR, 32'h08, 1, 8'h08); rd(RAW); rd(ID);                         // new edge and clear in the same clock: the edge wins
    wr(CLEAR, 32'hFF, 1, 8'h00); rd(RAW);
    wr(MASK, 32'h00); src(8'h20); src(8'h00); rd(RAW); rd(PEND); wr(MASK, 32'h20); rd(PEND); rd(ID); wr(CLEAR, 32'h20); rd(RAW);   // masked event stays latched
    wr(MASK, 32'hFF);

    cp_log("I4: edge sources, latch and clear");
    // I5: priority, one source and pairs of sources
    wr(EDGE, 32'h00);
    for (int i = 0; i < 8; i++) begin src(8'h1 << i); rd(ID); end
    for (int i = 0; i < 8; i++) for (int j = i + 1; j < 8; j++) begin src((8'h1 << i) | (8'h1 << j)); rd(ID); end
    src(8'h00); rd(ID);

    cp_log("I5: priority, one source and pairs of sources");
    // I6: mixed level and edge sources
    wr(EDGE, 32'h0F); wr(MASK, 32'hFF);
    src(8'hA5); rd(RAW); rd(PEND); rd(ID); src(8'h5A); rd(RAW); rd(PEND); rd(ID); src(8'h00); rd(RAW); rd(ID);
    wr(CLEAR, 32'hFF); rd(RAW); rd(ID);

    cp_log("I6: mixed level and edge sources");
    // I7: random operations
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99);
      bit [7:0] sv = $urandom;
      bit [31:0] d = $urandom;
      bit us = ($urandom_range(99) < 20);
      if (r < 20)      src(($urandom_range(1)) ? sv : (8'h1 << $urandom_range(7)));
      else if (r < 30) begin wr(MASK, d); end
      else if (r < 38) begin wr(EDGE, d); end
      else if (r < 50) begin wr(CLEAR, d, us, sv); end
      else if (r < 55) wr($urandom_range(7), d, us, sv);
      else if (r < 90) rd($urandom_range(7), us, sv);
      else             idle($urandom_range(1, 3));
    end
    idle(5);
    cp_log("I7: random operations");
    // O1: reset with a latched edge and an active level source, then normal operation
    src(8'h00); wr(MASK, 32'hFF); wr(EDGE, 32'h0F); wr(CLEAR, 32'hFF);
    src(8'h04); src(8'h80); idle(2); rd(RAW); rd(PEND); rd(ID);
    op(OP_RESET);
    for (int r = 0; r < 6; r++) rd(r);
    src(8'h00); wr(MASK, 32'hFF); wr(EDGE, 32'hFF); rd(RAW); rd(PEND); rd(ID);   // the latched edge of source 2 is gone
    wr(CLEAR, 32'hFF); src(8'h10); rd(RAW); rd(PEND); rd(ID); src(8'h00); idle(3);
    cp_log("O1: reset with a latched edge and an active level source, then normal operation");
  endtask

endclass
