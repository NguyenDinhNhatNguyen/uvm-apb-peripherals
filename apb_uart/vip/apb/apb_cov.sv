class apb_cov extends uvm_subscriber #(apb_item);
  `uvm_component_utils(apb_cov)
  apb_item t;
  covergroup cg;
    cp_rw:     coverpoint t.write  { bins rd = {0}; bins wr = {1}; }
    cp_slverr: coverpoint t.slverr { bins ok = {0}; bins err = {1}; }
    cp_waits:  coverpoint t.waits  { bins zero = {0}; bins one = {1}; bins few = {[2:7]}; bins many = {[8:$]}; }
    cx_rw_err:  cross cp_rw, cp_slverr;
    cx_rw_wait: cross cp_rw, cp_waits;
    cp_strb:   coverpoint t.strb iff (t.write) { bins none = {0}; bins part = {[1:14]}; bins full = {15}; }
    cp_b2b:    coverpoint t.b2b { bins idle = {0}; bins b2b = {1}; }
  endgroup
  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg = new();
  endfunction
  function void write(apb_item t);
    this.t = t;
    cg.sample();
  endfunction
endclass
