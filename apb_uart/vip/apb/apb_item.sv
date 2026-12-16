// One APB transfer. For a read, data is filled with PRDATA by the driver (active) or the monitor.
class apb_item extends uvm_sequence_item;
  `uvm_object_utils(apb_item)
  rand bit [31:0]   addr;
  rand bit          write;
  rand bit [31:0]   data;
  rand bit [3:0]    strb;     // APB4 write strobes, one per byte lane
  rand bit [2:0]    prot;     // APB4 protection type
  rand int unsigned idle;     // idle clocks the driver adds after the transfer
  bit               slverr;
  int unsigned      waits;    // wait states seen (PREADY low in ACCESS)
  bit               b2b;      // monitor: SETUP came right after the previous transfer, no idle clock
  constraint c_align { soft addr[1:0] == 0; }
  constraint c_idle  { soft idle inside {[0:3]}; }
  constraint c_strb  { !write -> strb == 0; }
  function new(string name = "apb_item");
    super.new(name);
  endfunction
  function string convert2string();
    return $sformatf("%s addr=0x%08h data=0x%08h strb=%h prot=%0d slverr=%0b waits=%0d", write ? "WR" : "RD", addr, data, strb, prot, slverr, waits);
  endfunction
  function void do_copy(uvm_object rhs);
    apb_item r;
    super.do_copy(rhs);
    $cast(r, rhs);
    addr = r.addr; write = r.write; data = r.data; strb = r.strb; prot = r.prot; idle = r.idle; slverr = r.slverr; waits = r.waits; b2b = r.b2b;
  endfunction
  function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    apb_item r;
    $cast(r, rhs);
    return addr == r.addr && write == r.write && data == r.data && strb == r.strb && prot == r.prot && slverr == r.slverr;
  endfunction
endclass

typedef uvm_sequencer #(apb_item) apb_sequencer;
