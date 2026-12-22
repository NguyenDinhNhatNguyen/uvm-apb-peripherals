typedef enum {OP_WR, OP_RD, OP_PIN, OP_PINWR, OP_PINRD, OP_WAIT, OP_RESET} gp_op_e;

// One operation of the driver
//   OP_WR / OP_RD : APB write or read of register offset `off` (0..7, byte address = off * 4)
//   OP_PIN        : put `pins` on gpio_in
//   OP_PINWR      : put `pins` on gpio_in in the same clock as the APB write (setup phase)
//   OP_PINRD      : same for an APB read. The access phase is then sampled 2 clocks after the pin change,
//                   inside the window where the 2 flip-flop synchronizer still shows the old value
//   OP_WAIT       : wait `wait_n` clocks
class gp_tlm extends uvm_sequence_item;

  `uvm_object_utils(gp_tlm)

  gp_op_e      op;
  bit [2:0]    off;
  bit [31:0]   data;
  bit [7:0]    pins;
  int unsigned wait_n;
  bit          b2b;         // OP_WR and OP_RD: the setup phase follows the last access phase with no idle clock

  function new(string name = "gp_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("op=%s off=%0d data=0x%08h pins=0x%02h wait=%0d", op.name(), off, data, pins, wait_n);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class gp_cycle extends uvm_object;

  `uvm_object_utils(gp_cycle)

  bit          rst;
  bit [4:0]    paddr;
  bit          psel, penable, pwrite, pready, pslverr;
  bit [31:0]   pwdata, prdata;
  bit [7:0]    gpio_in, gpio_out, gpio_oe;
  bit          irq;

  function new(string name = "gp_cycle");
    super.new(name);
  endfunction

endclass
