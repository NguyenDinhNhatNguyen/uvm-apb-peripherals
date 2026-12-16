// uvm_reg adapter for the APB master agent. The driver fills read data and slverr into the item it got,
// so provides_responses is 0 and bus2reg reads the same item back. Byte enables go to PSTRB.
class apb_reg_adapter extends uvm_reg_adapter;
  `uvm_object_utils(apb_reg_adapter)
  function new(string name = "apb_reg_adapter");
    super.new(name);
    supports_byte_enable = 1;
    provides_responses   = 0;
  endfunction
  virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    apb_item t = apb_item::type_id::create("t");
    t.addr  = rw.addr;
    t.write = (rw.kind == UVM_WRITE);
    t.data  = rw.data;
    t.strb  = t.write ? rw.byte_en[3:0] : 4'h0;
    t.prot  = 0;
    t.idle  = 0;
    return t;
  endfunction
  virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
    apb_item t;
    if (!$cast(t, bus_item))
      `uvm_fatal(get_name(), "bus2reg: item is not an apb_item")
    rw.kind    = t.write ? UVM_WRITE : UVM_READ;
    rw.addr    = t.addr;
    rw.data    = t.data;
    rw.byte_en = t.write ? t.strb : 4'hF;
    rw.status  = t.slverr ? UVM_NOT_OK : UVM_IS_OK;
  endfunction
endclass
