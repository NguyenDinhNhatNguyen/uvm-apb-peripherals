// Start-bit glitch (R7), clear and event in the same clock (R11), reset during a frame (R2).
class ua_edge_test extends ua_base_test;

  `uvm_component_utils(ua_edge_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this, "ua test running");
    wait_reset();
    do_glitch();
    do_race();
    do_rst();
    repeat (20) @(posedge apb_c.vif.PCLK);
    phase.drop_objection(this, "ua test done");
  endtask

endclass
