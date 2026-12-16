// Transmitter rules R4, R5, R13.
class ua_tx_test extends ua_base_test;

  `uvm_component_utils(ua_tx_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this, "ua test running");
    wait_reset();
    do_tx();
    repeat (20) @(posedge apb_c.vif.PCLK);
    phase.drop_objection(this, "ua test done");
  endtask

endclass
