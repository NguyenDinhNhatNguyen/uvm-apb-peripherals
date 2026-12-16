// All directed steps in order: registers, transmitter, receiver, errors and interrupt.
class ua_demo_test extends ua_base_test;

  `uvm_component_utils(ua_demo_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this, "ua test running");
    wait_reset();
    do_reg();
    do_tx();
    do_rx();
    do_err();
    repeat (20) @(posedge apb_c.vif.PCLK);
    phase.drop_objection(this, "ua test done");
  endtask

endclass
