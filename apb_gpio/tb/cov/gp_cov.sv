// Functional coverage: register x operation on every APB access, plus the pin and interrupt state per clock
class gp_cov extends uvm_component;

  `uvm_component_utils(gp_cov)

  uvm_analysis_imp #(gp_cycle, gp_cov) cov_imp;

  bit [2:0] off;
  bit       is_wr, slverr, irq;
  bit [7:0] dir, pins;

  covergroup cg_access;
    cp_reg: coverpoint off {
      bins data_out   = {0};
      bins dir        = {1};
      bins data_in    = {2};
      bins int_en     = {3};
      bins int_status = {4};
      bins unmapped   = {[5:7]};
    }
    cp_op: coverpoint is_wr { bins rd = {0}; bins wr = {1}; }
    cx_reg_op: cross cp_reg, cp_op;
    cp_slverr: coverpoint slverr { bins no = {0}; bins yes = {1}; }
  endgroup

  covergroup cg_state;
    cp_irq: coverpoint irq { bins low = {0}; bins high = {1}; }
    cp_dir: coverpoint dir {
      bins all_in  = {8'h00};
      bins all_out = {8'hFF};
      bins mixed   = {[8'h01:8'hFE]};
    }
    cp_pins: coverpoint pins {
      bins zero  = {8'h00};
      bins ones  = {8'hFF};
      bins mixed = {[8'h01:8'hFE]};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cov_imp   = new("cov_imp", this);
    cg_access = new;
    cg_state  = new;
  endfunction

  function void write(gp_cycle c);
    if (c.rst) return;
    irq = c.irq; dir = c.gpio_oe; pins = c.gpio_in;
    cg_state.sample();
    if (c.psel && c.penable) begin
      off = c.paddr[4:2]; is_wr = c.pwrite; slverr = c.pslverr;
      cg_access.sample();
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("cg_access=%0.1f%% cg_state=%0.1f%%",
              cg_access.get_inst_coverage(), cg_state.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
