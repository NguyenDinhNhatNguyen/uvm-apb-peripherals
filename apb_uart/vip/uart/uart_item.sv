// Driver side: data and the errors to inject. Monitor side: data received and the errors seen,
// plus the frame format it was received with (for coverage).
class uart_item extends uvm_sequence_item;
  `uvm_object_utils(uart_item)
  rand bit [7:0]    data;
  rand bit          bad_parity;   // driver: invert the parity bit (no effect when parity is PAR_NONE)
  rand bit          bad_stop;     // driver: send 0 in the first stop bit
  rand int unsigned idle_bits;    // driver: idle bit times after the frame
  rand int unsigned glitch_clks;  // driver: clocks the line is 0 before the frame, then 1 for one bit time. 0: no glitch
  bit               parity_err;   // monitor
  bit               frame_err;    // monitor
  int unsigned      data_bits;
  uart_parity_e     parity;
  int unsigned      stop_bits;
  constraint c_err  { soft bad_parity == 0; soft bad_stop == 0; soft glitch_clks == 0; }
  constraint c_idle { soft idle_bits inside {[0:2]}; }
  function new(string name = "uart_item");
    super.new(name);
  endfunction
  function string convert2string();
    return $sformatf("data=0x%02h parity_err=%0b frame_err=%0b (%0d%s%0d)", data, parity_err, frame_err,
                     data_bits, parity == PAR_NONE ? "N" : parity == PAR_EVEN ? "E" : "O", stop_bits);
  endfunction
endclass

typedef uvm_sequencer #(uart_item) uart_sequencer;
