// Receiver rules R7, R10, R14.
class ua_rx_test extends ua_base_test;

  `uvm_component_utils(ua_rx_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this, "ua test running");
    wait_reset();
    do_rx();
    repeat (20) @(posedge apb_c.vif.PCLK);
    phase.drop_objection(this, "ua test done");
  endtask

endclass
