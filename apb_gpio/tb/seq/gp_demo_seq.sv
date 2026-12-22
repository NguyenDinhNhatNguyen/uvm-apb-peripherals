// Directed tests for the rules of docs/spec.md, then random operations.
class gp_demo_seq extends uvm_sequence #(gp_tlm);

  `uvm_object_utils(gp_demo_seq)

  localparam bit [2:0] DATA_OUT = 0, DIR = 1, DATA_IN = 2, INT_EN = 3, INT_STATUS = 4;

  int unsigned num_rand = 300;

  function new(string name = "gp_demo_seq");
    super.new(name);
  endfunction

  task op(gp_op_e o, bit [2:0] off = 0, bit [31:0] data = 0, bit [7:0] pins = 0, int unsigned n = 0);
    gp_tlm req = gp_tlm::type_id::create("req");
    start_item(req);
    req.op = o; req.off = off; req.data = data; req.pins = pins; req.wait_n = n;
    finish_item(req);
  endtask

  task wr(bit [2:0] off, bit [31:0] d);                 op(OP_WR, off, d);        endtask
  task rd(bit [2:0] off);                               op(OP_RD, off);           endtask
  task pin(bit [7:0] p);                                op(OP_PIN, 0, 0, p);      endtask
  task idle(int unsigned n);                            op(OP_WAIT, 0, 0, 0, n);  endtask

  // APB transfers with no idle clock in between, the first one follows the last access
  task b2b(gp_op_e o, bit [2:0] off, bit [31:0] d = 0);
    gp_tlm req = gp_tlm::type_id::create("req");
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
    bit [7:0] pat[6] = '{8'h00, 8'hFF, 8'hAA, 8'h55, 8'h0F, 8'hF0};

    idle(3);
    // G1: reset values
    for (int r = 0; r < 5; r++) rd(r);

    cp_log("G1: reset values");
    // G2, G3: registers store the low 8 bits, pins follow
    foreach (pat[i]) begin wr(DATA_OUT, {24'hA5A5A5, pat[i]}); rd(DATA_OUT); end
    for (int b = 0; b < 8; b++) begin wr(DATA_OUT, 32'h1 << b); rd(DATA_OUT); end
    wr(DATA_OUT, 32'hFFFFFFFF); rd(DATA_OUT);
    foreach (pat[i]) begin wr(DIR, pat[i]); rd(DIR); end
    wr(INT_EN, 32'hFFFFFFFF); rd(INT_EN);
    wr(INT_EN, 32'h0);
    wr(DATA_OUT, 32'h0);
    wr(DIR, 32'h0);

    cp_log("G2, G3: registers store the low 8 bits, pins follow");
    // G4: DATA_IN shows the pins after 2 clocks, a write to it has no effect
    for (int gap = 0; gap < 4; gap++) begin
      pin(8'hA5 ^ gap); idle(gap); rd(DATA_IN);                // read after the pins settled: new value
      pin(8'h00);       idle(gap); rd(DATA_IN);
    end
    for (int i = 0; i < 6; i++) begin
      op(OP_PINRD, DATA_IN, 0, pat[i]); idle(4);               // read inside the 2 clock window: old value
      op(OP_PINRD, DATA_IN, 0, ~pat[i]); idle(4);
    end
    wr(DATA_IN, 32'hFFFFFFFF); rd(DATA_IN);

    cp_log("G4: DATA_IN shows the pins after 2 clocks, a write to it has no effect");
    // G5: interrupts only when enabled
    pin(8'h00); idle(4);
    pin(8'h0F); idle(4); rd(INT_STATUS);              // disabled: no interrupt
    pin(8'h00); idle(4);
    wr(INT_EN, 32'h3C);
    pin(8'hFF); idle(4); rd(INT_STATUS);              // only bits 2 to 5 pending
    cp_log("G5: interrupts only when enabled");
    // G6: write 0 does nothing, write 1 clears
    wr(INT_STATUS, 32'h00); rd(INT_STATUS);
    wr(INT_STATUS, 32'h0C); rd(INT_STATUS);
    wr(INT_STATUS, 32'hFFFFFFFF); rd(INT_STATUS);
    cp_log("G6: write 0 does nothing, write 1 clears");
    // G7: a new edge and a clear in or near the same clock
    for (int gap = 0; gap < 6; gap++) begin
      pin(8'h00); idle(4);
      pin(8'h3C); idle(gap);
      wr(INT_STATUS, 32'hFF);
      idle(3); rd(INT_STATUS); rd(DATA_IN);
      wr(INT_STATUS, 32'hFF);
    end

    cp_log("G7: a new edge and a clear in or near the same clock");
    // G9: unmapped offsets
    for (int o = 5; o < 8; o++) begin wr(o, 32'hFFFFFFFF); rd(o); end
    rd(DATA_OUT); rd(DIR); rd(INT_EN);                // unchanged by the unmapped writes

    cp_log("G9: unmapped offsets");
    // G11: random operations
    repeat (num_rand) begin
      int unsigned k = $urandom_range(99);
      if (k < 30)       rd($urandom_range(7));
      else if (k < 55)  wr($urandom_range(7), $urandom);
      else if (k < 72)  pin($urandom);
      else if (k < 82)  op(OP_PINWR, $urandom_range(7), $urandom, $urandom);
      else if (k < 92)  op(OP_PINRD, $urandom_range(7), 0, $urandom);
      else              idle($urandom_range(3));
    end
    idle(4);
    cp_log("G11: random operations");
    // G12: back-to-back APB transfers, write after write, read after write and write after read
    wr(DATA_OUT, 32'h11);
    b2b(OP_WR, DIR, 32'h22); b2b(OP_WR, INT_EN, 32'h33);
    b2b(OP_RD, DATA_OUT); b2b(OP_RD, DIR); b2b(OP_RD, INT_EN);
    for (int i = 0; i < 8; i++) begin b2b(OP_WR, DATA_OUT, 32'h1 << i); b2b(OP_RD, DATA_OUT); end
    idle(2);
    cp_log("G12: back-to-back APB transfers");
    // O1: reset with every register set, pins high and an interrupt pending
    pin(8'h00); idle(4);
    wr(INT_EN, 32'hFF); wr(DATA_OUT, 32'hA5); wr(DIR, 32'hFF);
    pin(8'hFF); idle(4); rd(INT_STATUS);
    op(OP_RESET);
    for (int r = 0; r < 5; r++) rd(r);
    wr(INT_STATUS, 32'hFF); wr(INT_EN, 32'h0F); pin(8'h00); idle(4); pin(8'h3C); idle(4); rd(INT_STATUS);
    wr(DATA_OUT, 32'h5A); rd(DATA_OUT);
    idle(4);
    cp_log("O1: reset with registers set and an interrupt pending, then normal operation");
  endtask

endclass
