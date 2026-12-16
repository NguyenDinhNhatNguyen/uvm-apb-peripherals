class apb_cfg extends uvm_object;
  `uvm_object_utils(apb_cfg)
  virtual apb_if         vif;
  uvm_active_passive_enum is_active     = UVM_ACTIVE;
  bit                    has_cov       = 1;
  int unsigned           ready_timeout = 64;   // clocks in ACCESS without PREADY before the driver gives up
  bit                    apb4          = 1;    // 0: APB3 bus, the master driver sends strb 4'hF on writes and prot 0
  // slave agent only
  int unsigned           min_wait      = 0;    // wait states per transfer, random in [min_wait, max_wait]
  int unsigned           max_wait      = 3;
  bit [31:0]             err_base      = 32'hFFFF_FFFF;   // PSLVERR for addresses at or above err_base
  function new(string name = "apb_cfg");
    super.new(name);
  endfunction
endclass
