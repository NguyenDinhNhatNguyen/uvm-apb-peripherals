// Error flags and interrupt, rules R6, R8, R9, R11, R12.
class ua_err_test extends ua_base_test;

  `uvm_component_utils(ua_err_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this, "ua test running");
    wait_reset();
    do_err();
    repeat (20) @(posedge apb_c.vif.PCLK);
    phase.drop_objection(this, "ua test done");
  endtask

endclass
