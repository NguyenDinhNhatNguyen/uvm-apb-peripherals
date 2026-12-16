// Base sequence with blocking write and read tasks, for directed tests and register adapters.
class apb_base_seq extends uvm_sequence #(apb_item);
  `uvm_object_utils(apb_base_seq)
  function new(string name = "apb_base_seq");
    super.new(name);
  endfunction
  task write(bit [31:0] a, bit [31:0] d, output bit slverr);
    apb_item t = apb_item::type_id::create("t");
    start_item(t);
    if (!t.randomize() with { addr == a; write == 1; data == d; strb == 4'hF; })
      `uvm_fatal(get_name(), "randomize failed")
    finish_item(t);
    slverr = t.slverr;
  endtask
  task read(bit [31:0] a, output bit [31:0] data, output bit slverr);
    apb_item t = apb_item::type_id::create("t");
    start_item(t);
    if (!t.randomize() with { addr == a; write == 0; })
      `uvm_fatal(get_name(), "randomize failed")
    finish_item(t);
    data   = t.data;
    slverr = t.slverr;
  endtask
endclass

// n random transfers with addresses in [addr_lo, addr_hi]
class apb_rand_seq extends apb_base_seq;
  `uvm_object_utils(apb_rand_seq)
  int unsigned n = 100;
  bit [31:0]   addr_lo = 0, addr_hi = 'hFF;
  function new(string name = "apb_rand_seq");
    super.new(name);
  endfunction
  task body();
    repeat (n) begin
      apb_item t = apb_item::type_id::create("t");
      start_item(t);
      if (!t.randomize() with { addr inside {[addr_lo:addr_hi]}; })
        `uvm_fatal(get_name(), "randomize failed")
      finish_item(t);
    end
  endtask
endclass
