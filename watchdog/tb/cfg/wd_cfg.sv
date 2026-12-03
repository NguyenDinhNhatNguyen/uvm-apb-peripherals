class wd_cfg extends uvm_object;

  `uvm_object_utils(wd_cfg)

  int unsigned num_rand = 300;   // random operations after the directed part

  function new(string name = "wd_cfg");
    super.new(name);
  endfunction

endclass
