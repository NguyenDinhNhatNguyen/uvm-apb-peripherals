// Directed tests for the registers, level and edge sources, mask, priority, clear and unmapped offsets, then random operations.
// Plusarg +NUM_RAND=<n> (default 300).
class ir_demo_test extends ir_base_test;

  `uvm_component_utils(ir_demo_test)

  ir_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = ir_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "tm test running");
    seq.start(env_h.agent.sequencer);
    repeat (10) @(posedge env_h.agent.driver.vif.clk);   // let the monitor see the last clocks
    phase.drop_objection(this, "tm test done");
  endtask

endclass
