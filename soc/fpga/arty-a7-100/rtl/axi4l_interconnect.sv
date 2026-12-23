/* Wrapper around ZipCPU/axilxbar */

module  axi4l_interconnect
  #(parameter axi_pkg::xbar_cfg_t Cfg = '0)
   (axi4l_if.slave                                      axim[Cfg.NoSlvPorts], // AXI4-Lite master interfaces
    axi4l_if.master                                     axis[Cfg.NoMstPorts], // AXI4-Lite slave interfaces
    input axi_pkg::xbar_rule_32_t [Cfg.NoAddrRules-1:0] addr_map);            // address map

   AXI_LITE #(.AXI_ADDR_WIDTH(32), .AXI_DATA_WIDTH(32)) slv_ports[Cfg.NoSlvPorts-1:0]();
   AXI_LITE #(.AXI_ADDR_WIDTH(32), .AXI_DATA_WIDTH(32)) mst_ports[Cfg.NoMstPorts-1:0]();

   axi_lite_xbar_intf
     #(.Cfg    (Cfg),
       .rule_t (axi_pkg::xbar_rule_32_t))
   u_axi_lite_xbar_if
     (.clk_i                 (axim[0].aclk),
      .rst_ni                (axim[0].aresetn),
      .slv_ports,
      .mst_ports,
      .addr_map_i            (addr_map),
      .en_default_mst_port_i ('0),
      .default_mst_port_i    ('{default: '0}));

   for (genvar i = 0; i < Cfg.NoSlvPorts; i++)
     assign
       slv_ports[i].aw_addr  = axim[i].awaddr,
       slv_ports[i].aw_prot  = axi_pkg::prot_t'(axim[i].awprot),
       slv_ports[i].aw_valid = axim[i].awvalid,
       axim[i].awready       = slv_ports[i].aw_ready,

       slv_ports[i].w_data   = axim[i].wdata,
       slv_ports[i].w_strb   = axim[i].wstrb,
       slv_ports[i].w_valid  = axim[i].wvalid,
       axim[i].wready        = slv_ports[i].w_ready,

       axim[i].bresp         = axi4l_pkg::resp_t'(slv_ports[i].b_resp),
       axim[i].bvalid        = slv_ports[i].b_valid,
       slv_ports[i].b_ready  = axim[i].bready,

       slv_ports[i].ar_addr  = axim[i].araddr,
       slv_ports[i].ar_prot  = axi_pkg::prot_t'(axim[i].arprot),
       slv_ports[i].ar_valid = axim[i].arvalid,
       axim[i].arready       = slv_ports[i].ar_ready,

       axim[i].rdata         = slv_ports[i].r_data,
       axim[i].rresp         = axi4l_pkg::resp_t'(slv_ports[i].r_resp),
       axim[i].rvalid        = slv_ports[i].r_valid,
       slv_ports[i].r_ready  = axim[i].rready;

   for (genvar i = 0; i < Cfg.NoMstPorts; i++)
     assign
       axis[i].awaddr        = mst_ports[i].aw_addr,
       axis[i].awprot        = axi4l_pkg::prot_t'(mst_ports[i].aw_prot),
       axis[i].awvalid       = mst_ports[i].aw_valid,
       mst_ports[i].aw_ready = axis[i].awready,

       axis[i].wdata         = mst_ports[i].w_data,
       axis[i].wstrb         = mst_ports[i].w_strb,
       axis[i].wvalid        = mst_ports[i].w_valid,
       mst_ports[i].w_ready  = axis[i].wready,

       mst_ports[i].b_resp   = axi_pkg::resp_t'(axis[i].bresp),
       mst_ports[i].b_valid  = axis[i].bvalid,
       axis[i].bready        = mst_ports[i].b_ready,

       axis[i].araddr        = mst_ports[i].ar_addr,
       axis[i].arprot        = axi4l_pkg::prot_t'(mst_ports[i].ar_prot),
       axis[i].arvalid       = mst_ports[i].ar_valid,
       mst_ports[i].ar_ready = axis[i].arready,

       mst_ports[i].r_data   = axis[i].rdata,
       mst_ports[i].r_resp   = axi_pkg::resp_t'(axis[i].rresp),
       mst_ports[i].r_valid  = axis[i].rvalid,
       axis[i].rready        = mst_ports[i].r_ready;
endmodule
