// 0x10 IER: one enable per ISR bit
class ua_reg_ier extends uvm_reg;
  `uvm_object_utils(ua_reg_ier)
  rand uvm_reg_field val;
  function new(string name = "ua_reg_ier");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    val = uvm_reg_field::type_id::create("val");
    val.configure(this, 6, 0, "RW", 0, 6'h00, 1, 1, 0);
  endfunction
endclass
