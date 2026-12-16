// Slave side of the bus. Active: responder + monitor. Passive: monitor only (a real slave answers).
class apb_slave_agent extends uvm_agent;
  `uvm_component_utils(apb_slave_agent)
  apb_cfg          cfg;
  apb_slave_driver driver;
  apb_monitor      monitor;
  apb_cov          cov;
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
    if (get_is_active() == UVM_ACTIVE) driver = apb_slave_driver::type_id::create("driver", this);
  endfunction
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    monitor.ap.connect(ap);
    if (cfg.has_cov) monitor.ap.connect(cov.analysis_export);
  endfunction
  function void end_of_elaboration_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("slave mode %s, waits %0d..%0d, PSLVERR from 0x%08h", get_is_active() == UVM_ACTIVE ? "ACTIVE" : "PASSIVE",
              cfg.min_wait, cfg.max_wait, cfg.err_base), UVM_LOW)
  endfunction
endclass
