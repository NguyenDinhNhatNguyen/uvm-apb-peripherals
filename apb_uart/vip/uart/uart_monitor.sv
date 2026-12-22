// Finds the falling edge of the start bit, then samples every bit in its middle.
// The second stop bit is not checked (a receiver only needs the first one).
class uart_monitor extends uvm_monitor;
  `uvm_component_utils(uart_monitor)
  uart_cfg        cfg;
  virtual uart_if vif;
  uvm_analysis_port #(uart_item) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
    if (!uvm_config_db #(uart_cfg)::get(this, "", "cfg", cfg) || cfg.vif == null)
      `uvm_fatal(get_name(), "No uart_cfg with a vif in the config db (key \"cfg\")")
    vif = cfg.vif;
  endfunction
  task run_phase(uvm_phase phase);
    uart_item t;
    int unsigned cpb, nb, sb;
    uart_parity_e par;
    forever begin
      @(posedge vif.clk iff vif.line === 1'b1);
      @(posedge vif.clk iff vif.line === 1'b0);
      cpb = cfg.clks_per_bit; nb = cfg.data_bits; par = cfg.parity; sb = cfg.stop_bits;
      repeat (cpb / 2 - 1) @(posedge vif.clk);
      if (vif.line !== 1'b0) continue;   // glitch, not a start bit
      t = uart_item::type_id::create("t");
      void'(t.begin_tr());               // begin time: middle of the start bit
      t.data = 0; t.data_bits = nb; t.parity = par; t.stop_bits = sb;
      for (int i = 0; i < nb; i++) begin
        repeat (cpb) @(posedge vif.clk);
        t.data[i] = vif.line;
      end
      if (par != PAR_NONE) begin
        repeat (cpb) @(posedge vif.clk);
        t.parity_err = (vif.line !== uart_parity_bit(t.data, nb, par));
      end
      repeat (cpb) @(posedge vif.clk);
      t.frame_err = (vif.line !== 1'b1);
      `uvm_info(get_name(), t.convert2string(), UVM_HIGH)
      ap.write(t);
    end
  endtask
endclass
