// APB agent (active) with the register model, UART agent on tx (passive), UART agent on rx (active),
// scoreboard and coverage. Prediction of the register model is explicit, from the APB monitor.
class ua_env extends uvm_env;

  `uvm_component_utils(ua_env)

  apb_agent                     apb;
  uart_agent                    tx_agt, rx_agt;
  ua_sb                         sb;
  ua_cov                        cov;
  ua_reg_block                  regs;
  apb_reg_adapter               adapter;
  uvm_reg_predictor #(apb_item) predictor;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    apb       = apb_agent::type_id::create("apb", this);
    tx_agt    = uart_agent::type_id::create("tx_agt", this);
    rx_agt    = uart_agent::type_id::create("rx_agt", this);
    sb        = ua_sb::type_id::create("sb", this);
    cov       = ua_cov::type_id::create("cov", this);
    predictor = uvm_reg_predictor #(apb_item)::type_id::create("predictor", this);
    adapter   = apb_reg_adapter::type_id::create("adapter");
    regs      = ua_reg_block::type_id::create("regs");
    regs.build();
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    regs.default_map.set_sequencer(apb.sequencer, adapter);
    regs.default_map.set_auto_predict(0);
    predictor.map     = regs.default_map;
    predictor.adapter = adapter;
    apb.ap.connect(predictor.bus_in);
    apb.ap.connect(sb.apb_imp);
    apb.ap.connect(cov.analysis_export);
    tx_agt.ap.connect(sb.tx_imp);
    rx_agt.driver.sent_ap.connect(sb.rx_imp);
  endfunction

endclass
