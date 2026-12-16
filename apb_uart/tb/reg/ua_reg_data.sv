// 0x00 DATA: a write pushes the TX FIFO, a read pops the RX FIFO. Excluded from the built-in register tests.
class ua_reg_data extends uvm_reg;
  `uvm_object_utils(ua_reg_data)
  rand uvm_reg_field data;
  function new(string name = "ua_reg_data");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    data = uvm_reg_field::type_id::create("data");
    data.configure(this, 8, 0, "RW", 1, 8'h00, 1, 0, 0);
  endfunction
endclass
