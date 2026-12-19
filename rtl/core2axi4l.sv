/* Core memory interface to AXI4-Lite converter */

module core2axi4l
  (
`ifndef FORMAL
   core_if.slave   core,
   axi4l_if.master axi
`else
   core_if        core,
   axi4l_if       axi
`endif
   );

   import axi4l_pkg::*;

   assign core.gnt = ((core.we && axi.awready && axi.wready) || (!core.we && axi.arready));

   // Write address channel
   assign
     axi.awvalid = (core.req && core.gnt && core.we),
     axi.awaddr  = core.addr,
     axi.awprot  = prot_t'('0);

   // Write data channel
   assign
     axi.wvalid = (core.req && core.gnt && core.we),
     axi.wdata  = core.wdata,
     axi.wstrb  = core.be;

   // Read address channel
   assign
     axi.arvalid = (core.req && core.gnt && !core.we),
     axi.araddr  = core.addr,
     axi.arprot  = prot_t'('0);

   // Response channels
   assign
     core.rvalid = (axi.rvalid || axi.bvalid),
     core.rdata  = axi.rdata,
     core.err    = (axi.rvalid && (axi.rresp != OKAY)) || (axi.bvalid && (axi.bresp != OKAY));

   assign
     axi.bready = 1'b1,
     axi.rready = 1'b1;
endmodule
