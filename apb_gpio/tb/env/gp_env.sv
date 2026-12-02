class gp_env extends uvm_env;

  `uvm_component_utils(gp_env)

  gp_agent  agent;
  gp_sb     sb;
  gp_cov    cov;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = gp_agent::type_id::create("agent", this);
    sb    = gp_sb::type_id::create("sb", this);
    cov   = gp_cov::type_id::create("cov", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
    agent.cyc_ap.connect(cov.cov_imp);
  endfunction

endclass
