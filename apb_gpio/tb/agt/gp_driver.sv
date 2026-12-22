// Resets the DUT, then executes the operations: APB write or read (setup phase, access phase), pin changes, waits.
class gp_driver extends uvm_driver #(gp_tlm);

  `uvm_component_utils(gp_driver)

  virtual gpio_if     vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual gpio_if)::get(this, "", "GPIO_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual gpio_if GPIO_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    gp_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS op #%0d: %s", n_op, req.convert2string()), UVM_HIGH)
      case (req.op)
        OP_WR:    apb(1, req.off, req.data, 0, 0, req.b2b);
        OP_RD:    apb(0, req.off, 0, 0, 0, req.b2b);
        OP_PIN:   begin @(posedge vif.clk); vif.gpio_in <= req.pins; end
        OP_PINWR: apb(1, req.off, req.data, 1, req.pins, req.b2b);
        OP_PINRD: apb(0, req.off, 0, 1, req.pins, req.b2b);
        OP_WAIT:  repeat (req.wait_n) @(posedge vif.clk);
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
  task apb(bit w, bit [2:0] off, bit [31:0] d, bit with_pins, bit [7:0] p, bit b2b);
    if (!b2b) @(posedge vif.clk);
    vif.PADDR   <= {off, 2'b00};
    vif.PWRITE  <= w;
    vif.PWDATA  <= d;
    vif.PSEL    <= 1;
    vif.PENABLE <= 0;
    if (with_pins) vif.gpio_in <= p;
    @(posedge vif.clk);
    vif.PENABLE <= 1;
    @(posedge vif.clk);
    vif.PSEL    <= 0;
    vif.PENABLE <= 0;
  endtask

endclass
