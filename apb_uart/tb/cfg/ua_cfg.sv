class ua_cfg extends uvm_object;

  `uvm_object_utils(ua_cfg)

  int unsigned num_rand = 200;   // random operations in ua_rand_test, plusarg +NUM_RAND=<n>

  function new(string name = "ua_cfg");
    super.new(name);
  endfunction

endclass
