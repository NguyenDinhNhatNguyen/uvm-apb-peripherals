// One item per completed transfer (PSEL && PENABLE && PREADY at a rising edge).
class apb_monitor extends uvm_monitor;
  `uvm_component_utils(apb_monitor)
  apb_cfg        cfg;
  virtual apb_if vif;
  uvm_analysis_port #(apb_item) ap;
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
    if (!uvm_config_db #(apb_cfg)::get(this, "", "cfg", cfg) || cfg.vif == null)
      `uvm_fatal(get_name(), "No apb_cfg with a vif in the config db (key \"cfg\")")
    vif = cfg.vif;
  endfunction
  task run_phase(uvm_phase phase);
    apb_item     t;
    int unsigned waits = 0;
    bit          done_last = 0;   // the previous edge ended a transfer
    bit          b2b = 0;
    forever begin
      @(posedge vif.PCLK);
      if (vif.PRESETn !== 1'b1) begin waits = 0; done_last = 0; continue; end
      if (vif.PSEL === 1'b1 && vif.PENABLE === 1'b0) begin b2b = done_last; waits = 0; end
      done_last = 0;
      if (vif.PSEL === 1'b1 && vif.PENABLE === 1'b1) begin
        if (vif.PREADY === 1'b1) begin
          t        = apb_item::type_id::create("t");
          t.addr   = vif.PADDR;
          t.write  = vif.PWRITE;
          t.data   = vif.PWRITE ? vif.PWDATA : vif.PRDATA;
          t.strb   = cfg.apb4 ? vif.PSTRB : (vif.PWRITE ? 4'hF : 4'h0);
          t.prot   = cfg.apb4 ? vif.PPROT : 3'h0;
          t.b2b    = b2b;
          done_last = 1;
          t.slverr = vif.PSLVERR;
          t.waits  = waits;
          waits    = 0;
          `uvm_info(get_name(), t.convert2string(), UVM_HIGH)
          ap.write(t);
        end
        else waits++;
      end
    end
  endtask
endclass
