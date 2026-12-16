class uart_cfg extends uvm_object;
  `uvm_object_utils(uart_cfg)
  virtual uart_if         vif;
  uvm_active_passive_enum is_active    = UVM_ACTIVE;
  bit                     has_cov      = 1;
  int unsigned            clks_per_bit = 16;
  int unsigned            data_bits    = 8;      // 5 to 8
  uart_parity_e           parity       = PAR_NONE;
  int unsigned            stop_bits    = 1;      // 1 or 2
  function new(string name = "uart_cfg");
    super.new(name);
  endfunction
  function void check();
    if (clks_per_bit < 4 || !(data_bits inside {[5:8]}) || !(stop_bits inside {1, 2}))
      `uvm_fatal(get_name(), $sformatf("bad uart_cfg: %s", convert2string()))
  endfunction
  function string convert2string();
    return $sformatf("clks_per_bit=%0d data_bits=%0d parity=%s stop_bits=%0d", clks_per_bit, data_bits, parity.name(), stop_bits);
  endfunction
endclass

// parity bit value for the data, before any error injection
function automatic bit uart_parity_bit(bit [7:0] d, int unsigned n, uart_parity_e p);
  bit x = 0;
  for (int i = 0; i < n; i++) x ^= d[i];
  return (p == PAR_ODD) ? !x : x;
endfunction
