// 0x08 CTRL
class ua_reg_ctrl extends uvm_reg;
  `uvm_object_utils(ua_reg_ctrl)
  rand uvm_reg_field tx_en;
  rand uvm_reg_field rx_en;
  rand uvm_reg_field dbits;
  rand uvm_reg_field parity;
  rand uvm_reg_field stop2;
  function new(string name = "ua_reg_ctrl");
    super.new(name, 32, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    tx_en = uvm_reg_field::type_id::create("tx_en");
    tx_en.configure(this, 1, 0, "RW", 0, 1'b0, 1, 1, 0);
    rx_en = uvm_reg_field::type_id::create("rx_en");
    rx_en.configure(this, 1, 1, "RW", 0, 1'b0, 1, 1, 0);
    dbits = uvm_reg_field::type_id::create("dbits");
    dbits.configure(this, 2, 2, "RW", 0, 2'd3, 1, 1, 0);
    parity = uvm_reg_field::type_id::create("parity");
    parity.configure(this, 2, 4, "RW", 0, 2'd0, 1, 1, 0);
    stop2 = uvm_reg_field::type_id::create("stop2");
    stop2.configure(this, 1, 6, "RW", 0, 1'b0, 1, 1, 0);
  endfunction
endclass
