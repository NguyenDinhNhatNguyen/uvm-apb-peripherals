typedef enum {OP_WR, OP_RD, OP_WAIT, OP_RESET} tm_op_e;

// One operation of the driver: APB write or read of register offset `off` (0..7, byte address = off * 4), or a wait
class tm_tlm extends uvm_sequence_item;

  `uvm_object_utils(tm_tlm)

  tm_op_e      op;
  bit [2:0]    off;
  bit [31:0]   data;
  int unsigned wait_n;
  bit          b2b;         // OP_WR and OP_RD: the setup phase follows the last access phase with no idle clock

  function new(string name = "tm_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("op=%s off=%0d data=0x%08h wait=%0d", op.name(), off, data, wait_n);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class tm_cycle extends uvm_object;

  `uvm_object_utils(tm_cycle)

  bit          rst;
  bit [4:0]    paddr;
  bit          psel, penable, pwrite, pready, pslverr;
  bit [31:0]   pwdata, prdata;
  bit          irq, pwm;

  function new(string name = "tm_cycle");
    super.new(name);
  endfunction

endclass
