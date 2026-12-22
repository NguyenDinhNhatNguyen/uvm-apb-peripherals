// Resets the DUT, then executes the operations: APB write or read (setup phase, access phase) and waits.
class ir_driver extends uvm_driver #(ir_tlm);

  `uvm_component_utils(ir_driver)

  virtual ir_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ir_if)::get(this, "", "IR_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ir_if IR_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ir_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS op #%0d: %s", n_op, req.convert2string()), UVM_HIGH)
      case (req.op)
        OP_WR:   apb(1, req.off, req.data, req.use_src, req.src);
        OP_RD:   apb(0, req.off, 0, req.use_src, req.src);
        OP_SRC:  begin @(posedge vif.clk); vif.src <= req.src; end
        OP_WAIT: repeat (req.wait_n) @(posedge vif.clk);
        OP_RESET: begin   // the pins keep their values during the reset
          @(negedge vif.clk);
          clk_rst_vif.rst = 1;
          repeat (2) @(negedge vif.clk);
          clk_rst_vif.rst = 0;
        end
      endcase
      seq_item_port.item_done();
    end
  endtask

  // setup phase (clock k), access phase (clock k+1), the DUT samples the access at clock k+2
  task apb(bit w, bit [2:0] off, bit [31:0] d, bit us, bit [7:0] sv);
    @(posedge vif.clk);
    vif.PADDR   <= {off, 2'b00};
    vif.PWRITE  <= w;
    vif.PWDATA  <= d;
    vif.PSEL    <= 1;
    vif.PENABLE <= 0;
    @(posedge vif.clk);
    vif.PENABLE <= 1;
    if (us) vif.src <= sv;       // the new value is seen in the access phase, with the write or read
    @(posedge vif.clk);
    vif.PSEL    <= 0;
    vif.PENABLE <= 0;
  endtask

endclass
