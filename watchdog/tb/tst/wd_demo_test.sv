// Directed tests for expiry, kicks, wrong keys, status and unmapped offsets, then random operations.
// Plusarg +NUM_RAND=<n> (default 300).
class wd_demo_test extends wd_base_test;

  `uvm_component_utils(wd_demo_test)

  wd_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = wd_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "wd test running");
    seq.start(env_h.agent.sequencer);
    repeat (10) @(posedge env_h.agent.driver.vif.clk);   // let the monitor see the last clocks
    phase.drop_objection(this, "wd test done");
  endtask

endclass
