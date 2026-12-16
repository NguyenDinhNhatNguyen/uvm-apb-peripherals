class uart_cov extends uvm_subscriber #(uart_item);
  `uvm_component_utils(uart_cov)
  uart_item t;
  covergroup cg;
    cp_bits:   coverpoint t.data_bits { bins b[] = {[5:8]}; }
    cp_parity: coverpoint t.parity;
    cp_stop:   coverpoint t.stop_bits { bins s[] = {1, 2}; }
    cp_err:    coverpoint {t.parity_err, t.frame_err} { bins none = {2'b00}; bins par = {2'b10}; bins frame = {2'b01}; bins both = {2'b11}; }
    cp_data:   coverpoint (t.data == 0 ? 0 : t.data == (8'hFF >> (8 - t.data_bits)) ? 2 : 1) { bins zero = {0}; bins mid = {1}; bins ones = {2}; }
    cx_format: cross cp_bits, cp_parity, cp_stop;
  endgroup
  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg = new();
  endfunction
  function void write(uart_item t);
    this.t = t;
    cg.sample();
  endfunction
endclass
