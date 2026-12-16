// 0x04 STATUS, read only. Fields are not volatile so uvm_reg_hw_reset_seq checks their reset value,
// the scoreboard checks them after that.
class ua_reg_status extends uvm_reg;
  `uvm_object_utils(ua_reg_status)
  rand uvm_reg_field tx_empty;
  rand uvm_reg_field tx_full;
  rand uvm_reg_field rx_empty;
  rand uvm_reg_field rx_full;
  rand uvm_reg_field tx_busy;
  function new(string name = "ua_reg_status");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    tx_empty = uvm_reg_field::type_id::create("tx_empty");
    tx_empty.configure(this, 1, 0, "RO", 0, 1'b1, 1, 1, 0);
    tx_full = uvm_reg_field::type_id::create("tx_full");
    tx_full.configure(this, 1, 1, "RO", 0, 1'b0, 1, 1, 0);
    rx_empty = uvm_reg_field::type_id::create("rx_empty");
    rx_empty.configure(this, 1, 2, "RO", 0, 1'b1, 1, 1, 0);
    rx_full = uvm_reg_field::type_id::create("rx_full");
    rx_full.configure(this, 1, 3, "RO", 0, 1'b0, 1, 1, 0);
    tx_busy = uvm_reg_field::type_id::create("tx_busy");
    tx_busy.configure(this, 1, 4, "RO", 0, 1'b0, 1, 1, 0);
  endfunction
endclass
