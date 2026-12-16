// APB slave responder with a sparse memory. Each transfer gets a random number of wait states in
// [cfg.min_wait, cfg.max_wait]. Addresses at or above cfg.err_base answer PSLVERR, are not written and read as 0.
// The memory is cleared by reset. store() is virtual so a test can inject a bug.
class apb_slave_driver extends uvm_driver #(apb_item);
  `uvm_component_utils(apb_slave_driver)
  apb_cfg        cfg;
  virtual apb_if vif;
  bit [31:0]     mem [bit [31:0]];
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(apb_cfg)::get(this, "", "cfg", cfg) || cfg.vif == null)
      `uvm_fatal(get_name(), "No apb_cfg with a vif in the config db (key \"cfg\")")
    vif = cfg.vif;
  endfunction
  task run_phase(uvm_phase phase);
    quiet();
    forever begin
      @(posedge vif.PCLK);
      if (vif.PRESETn !== 1'b1) begin
        mem.delete();
        quiet();
      end
      else if (vif.PSEL === 1'b1 && vif.PENABLE === 1'b0) respond();
    end
  endtask
  function void quiet();
    vif.PREADY  <= 0;
    vif.PSLVERR <= 0;
    vif.PRDATA  <= 0;
  endfunction
  // called at the edge that samples SETUP, returns at the edge that ends the transfer
  task respond();
    int unsigned n = $urandom_range(cfg.max_wait, cfg.min_wait);
    bit [31:0]   a = vif.PADDR;
    bit          w = vif.PWRITE;
    bit [31:0]   d = vif.PWDATA;
    bit [3:0]    s = cfg.apb4 ? vif.PSTRB : 4'hF;
    bit          err = (a >= cfg.err_base);
    vif.PREADY <= 0;
    repeat (n) @(posedge vif.PCLK);
    vif.PREADY  <= 1;
    vif.PSLVERR <= err;
    vif.PRDATA  <= (!w && !err && mem.exists(a)) ? mem[a] : 32'h0;
    @(posedge vif.PCLK);
    if (w && !err) store(a, d, s);
    quiet();
  endtask
  virtual function void store(bit [31:0] a, bit [31:0] d, bit [3:0] s);
    bit [31:0] old = mem.exists(a) ? mem[a] : 32'h0;
    for (int b = 0; b < 4; b++) if (s[b]) old[8*b +: 8] = d[8*b +: 8];
    mem[a] = old;
  endfunction
endclass
