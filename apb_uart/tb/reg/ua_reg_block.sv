// Register map of docs/spec.md. DATA is left out of the built-in register tests (a read pops the RX FIFO),
// STATUS and ISR are left out of the bit-bash test (their bits follow the FIFOs and the line).
class ua_reg_block extends uvm_reg_block;
  `uvm_object_utils(ua_reg_block)
  rand ua_reg_data   DATA;
  rand ua_reg_status STATUS;
  rand ua_reg_ctrl   CTRL;
  rand ua_reg_baud   BAUD;
  rand ua_reg_ier    IER;
  rand ua_reg_isr    ISR;
  function new(string name = "ua_reg_block");
    super.new(name, UVM_NO_COVERAGE);
  endfunction
  virtual function void build();
    default_map = create_map("map", 0, 4, UVM_LITTLE_ENDIAN);
    DATA   = ua_reg_data::type_id::create("DATA");
    STATUS = ua_reg_status::type_id::create("STATUS");
    CTRL   = ua_reg_ctrl::type_id::create("CTRL");
    BAUD   = ua_reg_baud::type_id::create("BAUD");
    IER    = ua_reg_ier::type_id::create("IER");
    ISR    = ua_reg_isr::type_id::create("ISR");
    DATA.configure(this);   DATA.build();
    STATUS.configure(this); STATUS.build();
    CTRL.configure(this);   CTRL.build();
    BAUD.configure(this);   BAUD.build();
    IER.configure(this);    IER.build();
    ISR.configure(this);    ISR.build();
    default_map.add_reg(DATA,   'h00, "RW");
    default_map.add_reg(STATUS, 'h04, "RO");
    default_map.add_reg(CTRL,   'h08, "RW");
    default_map.add_reg(BAUD,   'h0C, "RW");
    default_map.add_reg(IER,    'h10, "RW");
    default_map.add_reg(ISR,    'h14, "RW");
    uvm_resource_db #(bit)::set({"REG::", DATA.get_full_name()}, "NO_REG_TESTS", 1);
    uvm_resource_db #(bit)::set({"REG::", STATUS.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1);
    uvm_resource_db #(bit)::set({"REG::", ISR.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1);
    lock_model();
  endfunction
endclass
