// 0x0C BAUD: PCLK cycles per bit
class ua_reg_baud extends uvm_reg;
  `uvm_object_utils(ua_reg_baud)
  rand uvm_reg_field val;
  function new(string name = "ua_reg_baud");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    val = uvm_reg_field::type_id::create("val");
    val.configure(this, 16, 0, "RW", 0, 16'h0010, 1, 1, 0);
  endfunction
endclass
