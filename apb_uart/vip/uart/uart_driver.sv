class uart_driver extends uvm_driver #(uart_item);
  `uvm_component_utils(uart_driver)
  uart_cfg        cfg;
  virtual uart_if vif;
  uvm_analysis_port #(uart_item) sent_ap;   // what was sent, with the format, for a scoreboard
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sent_ap = new("sent_ap", this);
    if (!uvm_config_db #(uart_cfg)::get(this, "", "cfg", cfg) || cfg.vif == null)
      `uvm_fatal(get_name(), "No uart_cfg with a vif in the config db (key \"cfg\")")
    vif = cfg.vif;
  endfunction
  task run_phase(uvm_phase phase);
    uart_item t;
    vif.line <= 1'b1;
    forever begin
      seq_item_port.get_next_item(t);
      drive(t);
      seq_item_port.item_done();
    end
  endtask
  task bit_out(bit b);
    vif.line <= b;
    repeat (cfg.clks_per_bit) @(posedge vif.clk);
  endtask
  task drive(uart_item t);
    uart_item s;
    cfg.check();
    @(posedge vif.clk);
    if (t.glitch_clks > 0) begin
      vif.line <= 1'b0;
      repeat (t.glitch_clks) @(posedge vif.clk);
      bit_out(1);
    end
    bit_out(0);
    for (int i = 0; i < cfg.data_bits; i++) bit_out(t.data[i]);
    if (cfg.parity != PAR_NONE) bit_out(uart_parity_bit(t.data, cfg.data_bits, cfg.parity) ^ t.bad_parity);
    bit_out(!t.bad_stop);
    if (cfg.stop_bits == 2) bit_out(1);
    vif.line <= 1'b1;
    repeat (t.idle_bits * cfg.clks_per_bit) @(posedge vif.clk);
    s = uart_item::type_id::create("s");
    s.data       = t.data & ((1 << cfg.data_bits) - 1);
    s.parity_err = t.bad_parity && cfg.parity != PAR_NONE;
    s.frame_err  = t.bad_stop;
    s.data_bits  = cfg.data_bits;
    s.parity     = cfg.parity;
    s.stop_bits  = cfg.stop_bits;
    sent_ap.write(s);
  endtask
endclass
