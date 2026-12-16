// n random frames; err_pct percent of them carry an injected parity or stop-bit error
class uart_rand_seq extends uvm_sequence #(uart_item);
  `uvm_object_utils(uart_rand_seq)
  int unsigned n = 10;
  int unsigned err_pct = 0;
  function new(string name = "uart_rand_seq");
    super.new(name);
  endfunction
  task body();
    repeat (n) begin
      uart_item t = uart_item::type_id::create("t");
      start_item(t);
      if (!t.randomize() with { data dist {8'h00 := 5, 8'hFF := 5, [8'h01:8'hFE] :/ 90}; }) `uvm_fatal(get_name(), "randomize failed")
      t.bad_parity = ($urandom_range(99) < err_pct);
      t.bad_stop   = ($urandom_range(99) < err_pct);
      finish_item(t);
    end
  endtask
endclass
