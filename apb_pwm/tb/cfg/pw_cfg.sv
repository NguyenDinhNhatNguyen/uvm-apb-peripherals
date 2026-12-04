class pw_cfg extends uvm_object;

  `uvm_object_utils(pw_cfg)

  int unsigned num_rand = 400;   // random operations after the directed part

  function new(string name = "pw_cfg");
    super.new(name);
  endfunction

endclass
