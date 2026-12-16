// 0x14 ISR: [1:0] levels, [5:2] sticky, write 1 to clear. Not volatile, see ua_reg_status.
class ua_reg_isr extends uvm_reg;
  `uvm_object_utils(ua_reg_isr)
  rand uvm_reg_field rx_not_empty;
  rand uvm_reg_field tx_empty;
  rand uvm_reg_field parity_err;
  rand uvm_reg_field frame_err;
  rand uvm_reg_field rx_overrun;
  rand uvm_reg_field tx_ovf;
  function new(string name = "ua_reg_isr");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    rx_not_empty = uvm_reg_field::type_id::create("rx_not_empty");
    rx_not_empty.configure(this, 1, 0, "RO", 0, 1'b0, 1, 1, 0);
    tx_empty = uvm_reg_field::type_id::create("tx_empty");
    tx_empty.configure(this, 1, 1, "RO", 0, 1'b1, 1, 1, 0);
    parity_err = uvm_reg_field::type_id::create("parity_err");
    parity_err.configure(this, 1, 2, "W1C", 0, 1'b0, 1, 1, 0);
    frame_err = uvm_reg_field::type_id::create("frame_err");
    frame_err.configure(this, 1, 3, "W1C", 0, 1'b0, 1, 1, 0);
    rx_overrun = uvm_reg_field::type_id::create("rx_overrun");
    rx_overrun.configure(this, 1, 4, "W1C", 0, 1'b0, 1, 1, 0);
    tx_ovf = uvm_reg_field::type_id::create("tx_ovf");
    tx_ovf.configure(this, 1, 5, "W1C", 0, 1'b0, 1, 1, 0);
  endfunction
endclass
