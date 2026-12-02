class gp_cfg extends uvm_object;

  `uvm_object_utils(gp_cfg)

  int unsigned num_rand = 300;   // random operations after the directed part

  function new(string name = "gp_cfg");
    super.new(name);
  endfunction

endclass
