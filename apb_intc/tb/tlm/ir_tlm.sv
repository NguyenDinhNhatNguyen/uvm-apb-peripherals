typedef enum {OP_WR, OP_RD, OP_WAIT, OP_SRC, OP_RESET} ir_op_e;

// One operation of the driver: APB write or read of register offset `off` (0..7, byte address = off * 4), or a wait
class ir_tlm extends uvm_sequence_item;

  `uvm_object_utils(ir_tlm)

  ir_op_e      op;
  bit [2:0]    off;
  bit [31:0]   data;
  int unsigned wait_n;
  bit          use_src;     // OP_WR and OP_RD: also change the sources at the setup phase
  bit [7:0]    src;         // new value of the sources (OP_SRC: one clock)

  function new(string name = "ir_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("op=%s off=%0d data=0x%08h wait=%0d use_src=%0b src=0x%02h", op.name(), off, data, wait_n, use_src, src);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class ir_cycle extends uvm_object;

  `uvm_object_utils(ir_cycle)

  bit          rst;
  bit [4:0]    paddr;
  bit          psel, penable, pwrite, pready, pslverr;
  bit [31:0]   pwdata, prdata;
  bit          irq;
  bit [7:0]    src;

  function new(string name = "ir_cycle");
    super.new(name);
  endfunction

endclass
