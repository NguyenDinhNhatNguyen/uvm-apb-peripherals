// One frame on the rx line, with optional parity or stop-bit error, then `idle` bit times of idle line.
class ua_frame_seq extends uvm_sequence #(uart_item);

  `uvm_object_utils(ua_frame_seq)

  bit [7:0]    d;
  bit          bad_par, bad_stop;
  int unsigned idle = 1;

  function new(string name = "ua_frame_seq");
    super.new(name);
  endfunction

  task body;
    uart_item t = uart_item::type_id::create("t");
    start_item(t);
    t.data       = d;
    t.bad_parity = bad_par;
    t.bad_stop   = bad_stop;
    t.idle_bits  = idle;
    finish_item(t);
  endtask

endclass
