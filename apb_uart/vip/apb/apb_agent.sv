// is_active comes from the cfg object, not from the config db field, so it works the same on UVM 1.1d and 1800.2.
class apb_agent extends uvm_agent;
  `uvm_component_utils(apb_agent)
  apb_cfg           cfg;
  apb_sequencer     sequencer;
  apb_master_driver driver;
  apb_monitor       monitor;
  apb_cov           cov;
  uvm_analysis_port #(apb_item) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(apb_cfg)::get(this, "", "cfg", cfg))
      `uvm_fatal(get_name(), "No apb_cfg in the config db (key \"cfg\")")
    is_active = cfg.is_active;
    uvm_config_db #(apb_cfg)::set(this, "*", "cfg", cfg);
    ap      = new("ap", this);
    monitor = apb_monitor::type_id::create("monitor", this);
    if (cfg.has_cov) cov = apb_cov::type_id::create("cov", this);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer = apb_sequencer::type_id::create("sequencer", this);
      driver    = apb_master_driver::type_id::create("driver", this);
    end
  endfunction
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    monitor.ap.connect(ap);
    if (cfg.has_cov) monitor.ap.connect(cov.analysis_export);
    if (get_is_active() == UVM_ACTIVE) driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
  function void end_of_elaboration_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("mode %s", get_is_active() == UVM_ACTIVE ? "ACTIVE" : "PASSIVE"), UVM_LOW)
  endfunction
endclass
