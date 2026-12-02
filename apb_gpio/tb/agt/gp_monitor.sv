// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle,
// because the DUT registers are unknown before the reset.
class gp_monitor extends uvm_monitor;

  `uvm_component_utils(gp_monitor)

  virtual gpio_if vif;
  uvm_analysis_port #(gp_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual gpio_if)::get(this, "", "GPIO_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual gpio_if GPIO_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    gp_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = gp_cycle::type_id::create("c");
        c.rst     = (vif.rst === 1'b1);
        c.paddr   = vif.PADDR;   c.psel    = vif.PSEL;     c.penable = vif.PENABLE;
        c.pwrite  = vif.PWRITE;  c.pwdata  = vif.PWDATA;   c.prdata  = vif.PRDATA;
        c.pready  = vif.PREADY;  c.pslverr = vif.PSLVERR;
        c.gpio_in = vif.gpio_in; c.gpio_out = vif.gpio_out; c.gpio_oe = vif.gpio_oe;
        c.irq     = vif.irq;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
