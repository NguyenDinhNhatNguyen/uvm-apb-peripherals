class uart_agent extends uvm_agent;
  `uvm_component_utils(uart_agent)
  uart_cfg       cfg;
  uart_sequencer sequencer;
  uart_driver    driver;
  uart_monitor   monitor;
  uart_cov       cov;
  uvm_analysis_port #(uart_item) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(uart_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal(get_name(), "No uart_cfg in the config db (key \"cfg\")")
    is_active = cfg.is_active;
    uvm_config_db #(uart_cfg)::set(this, "*", "cfg", cfg);
    ap      = new("ap", this);
    monitor = uart_monitor::type_id::create("monitor", this);
    if (cfg.has_cov) cov = uart_cov::type_id::create("cov", this);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer = uart_sequencer::type_id::create("sequencer", this);
      driver    = uart_driver::type_id::create("driver", this);
    end
  endfunction
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    monitor.ap.connect(ap);
    if (cfg.has_cov) monitor.ap.connect(cov.analysis_export);
    if (get_is_active() == UVM_ACTIVE) driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
  function void end_of_elaboration_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("mode %s, %s", get_is_active() == UVM_ACTIVE ? "ACTIVE" : "PASSIVE", cfg.convert2string()), UVM_LOW)
  endfunction
endclass
