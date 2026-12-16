// Random operations. Plusarg +NUM_RAND=<n> (default 200).
class ua_rand_test extends ua_base_test;

  `uvm_component_utils(ua_rand_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    phase.raise_objection(this, "ua test running");
    wait_reset();
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    do_rand(tb_cfg.num_rand);
    repeat (20) @(posedge apb_c.vif.PCLK);
    phase.drop_objection(this, "ua test done");
  endtask

endclass
