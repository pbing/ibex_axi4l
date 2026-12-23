/* SoC Toplevel */

/*
 AXI-Lite crossbar parameters:
 
 | Parameter   | combinational       | registered             |
 |-------------|---------------------|------------------------|
 | FallThrough | 1'b1                | 1'b0                   |
 | LatencyMode | axi_pkg::NO_LATENCY | axi_pkg::CUT_ALL_PORTS |
 */
module ibex_soc
  #(parameter bit                     ICache      = 1'b0, // 0:prefetch buffer, 1:instruction cache
    parameter bit                     FallThrough = 1'b1,
    parameter axi_pkg::xbar_latency_e LatencyMode = axi_pkg::NO_LATENCY)
   (input  logic            clk100mhz,
    input  logic            ck_rst_n,

    input  logic [3:0]      sw,
    output logic [3:0][2:0] ledrgb,
    output logic [3:0]      led,
    input  logic [3:0]      btn
`ifndef SYNTHESIS
    ,
    input  logic            tck,
    input  logic            trst_n,
    input  logic            tms,
    input  logic            tdi,
    output wire             tdo
`endif
    );

   import ibex_pkg::*;
   import axi4l_pkg::addr_t;

   localparam int unsigned NoMasters = 3;
   localparam int unsigned NoSlaves  = 7;

   localparam addr_t ram_base_addr    = 'h00000000;
   localparam addr_t ram_size         = 'h10000;

   localparam addr_t sw_base_addr     = 'h10000000;
   localparam addr_t sw_size          = 'h1000;

   localparam addr_t ledrgb_base_addr = 'h10001000;
   localparam addr_t ledrgb_size      = 'h1000;

   localparam addr_t led_base_addr    = 'h10002000;
   localparam addr_t led_size         = 'h1000;

   localparam addr_t btn_base_addr    = 'h10003000;
   localparam addr_t btn_size         = 'h1000;

   localparam addr_t timer_base_addr  = 'h10004000;
   localparam addr_t timer_size       = 'h1000;

   localparam addr_t dm_base_addr     = 'h1A110000;
   localparam addr_t dm_size          = 'h1000;

   logic          clk;
   logic          rst_n;

   logic          debug_req;
   dm::hartinfo_t hartinfo = '{zero1: 0,
                               nscratch: 2,   // Debug module needs at least two scratch regs
                               zero0: 0,
                               dataaccess: 1, // data registers are memory mapped in the debugger
                               datasize: dm::DataCount,
                               dataaddr: dm::DataAddr};
   logic          dmi_rst_n;
   logic          dmi_req_valid;
   logic          dmi_req_ready;
   dm::dmi_req_t  dmi_req;
   logic          dmi_resp_valid;
   logic          dmi_resp_ready;
   dm::dmi_resp_t dmi_resp;

   logic          timer_irq;

`ifndef SYNTHESIS
   logic tdo_o;
   logic tdo_oe;

   assign tdo = tdo_oe ? tdo_o : 1'bz;
`else
   logic tck    = 1'b0;
   logic tms    = 1'b1;
   logic trst_n = 1'b1;
   logic tdi    = 1'b0;
   logic tdo_o;
   logic tdo_oe;
`endif

   axi4l_if axim[NoMasters] (.aclk (clk), .aresetn (rst_n));
   axi4l_if axis[NoSlaves] (.aclk (clk), .aresetn (rst_n));

   crg u_crg
     (.clk100m   (clk100mhz),
      .ext_rst_n (ck_rst_n),
      .rst_n,
      .clk);

   axi4l_ibex_top
     #(.RegFile       (RegFileFPGA),
       .ICache        (ICache),
       .DbgTriggerEn  (1'b1),
       .DbgHwBreakNum (4))
   u_axi_ibex_top
     (.clk,
      .rst_n,
      .instr_axi                (axim[2]),
      .data_axi                 (axim[1]),

      .test_en                  (1'b0),
      .ram_cfg_icache_tag_i     ('{default: prim_ram_1p_pkg::RAM_1P_CFG_REQ_DEFAULT}),
      .ram_cfg_icache_tag_o     (),
      .ram_cfg_icache_data_i    ('{default: prim_ram_1p_pkg::RAM_1P_CFG_REQ_DEFAULT}),
      .ram_cfg_icache_data_o    (),

      .hart_id                  (32'h00000000),
      .boot_addr                (32'h00000000),

      .irq_software             (1'b0),
      .irq_timer                (timer_irq),
      .irq_external             (1'b0),
      .irq_fast                 (15'h0000),
      .irq_nm                   (1'b0),

      .scramble_key_valid       (1'b0),
      .scramble_key             ('0),
      .scramble_nonce           ('0),
      .scramble_req             (),

      .debug_req,
      .crash_dump               (),
      .double_fault_seen        (),

      .fetch_enable             (ibex_pkg::IbexMuBiOn),
      .mcounteren_writable      (ibex_pkg::IbexMuBiOn),
      .alert_minor              (),
      .alert_major_internal     (),
      .alert_major_bus          (),
      .core_sleep               (),

      .scan_rst_n               (1'b1),

      .lockstep_cmp_en          (),

      .data_req_shadow          (),
      .data_we_shadow           (),
      .data_be_shadow           (),
      .data_addr_shadow         (),
      .data_wdata_shadow        (),
      .data_wdata_intg_shadow   (),

      .instr_req_shadow         (),
      .instr_addr_shadow        ());

   axi4l_dm_top u_dm_top
     (.clk,
      .rst_n,

      .next_dm_addr (32'h00000000),
      .testmode     (1'b0),
      .ndmreset     (),
      .ndmreset_ack (1'b0),
      .dmactive     (),
      .debug_req,
      .unavailable  ('0),
      .hartinfo,

      .axis         (axis[1]),
      .axim         (axim[0]),

      .dmi_rst_n,
      .dmi_req_valid,
      .dmi_req_ready,
      .dmi_req,

      .dmi_resp_valid,
      .dmi_resp_ready,
      .dmi_resp);

   dmi_jtag u_dmi_jtag
     (.clk_i            (clk),
      .rst_ni           (rst_n),
      .testmode_i       (1'b0),

      .dmi_rst_no       (dmi_rst_n),
      .dmi_req_o        (dmi_req),
      .dmi_req_valid_o  (dmi_req_valid),
      .dmi_req_ready_i  (dmi_req_ready),

      .dmi_resp_i       (dmi_resp),
      .dmi_resp_ready_o (dmi_resp_ready),
      .dmi_resp_valid_i (dmi_resp_valid),

      .tck_i            (tck),
      .tms_i            (tms),
      .trst_ni          (trst_n),
      .td_i             (tdi),
      .td_o             (tdo_o),
      .tdo_oe_o         (tdo_oe));

   localparam axi_pkg::xbar_cfg_t xbar_cfg = '{NoSlvPorts: NoMasters,
                                               NoMstPorts: NoSlaves,
                                               MaxMstTrans: 16,
                                               MaxSlvTrans: 16,
                                               FallThrough: FallThrough,
                                               LatencyMode: LatencyMode,
                                               PipelineStages: 0,
                                               AxiIdWidthSlvPorts: 0,
                                               AxiIdUsedSlvPorts: 0,
                                               UniqueIds: 0,
                                               AxiAddrWidth: 32,
                                               AxiDataWidth: 32,
                                               NoAddrRules: NoSlaves};

   localparam axi_pkg::xbar_rule_32_t [NoSlaves-1:0] AddrMap =
              '{'{idx: 0, start_addr: ram_base_addr,    end_addr: ram_base_addr + ram_size},
                '{idx: 1, start_addr: dm_base_addr,     end_addr: dm_base_addr + dm_size},
                '{idx: 2, start_addr: sw_base_addr,     end_addr: sw_base_addr + sw_size},
                '{idx: 3, start_addr: ledrgb_base_addr, end_addr: ledrgb_base_addr + ledrgb_size},
                '{idx: 4, start_addr: led_base_addr,    end_addr: led_base_addr + led_size},
                '{idx: 5, start_addr: btn_base_addr,    end_addr: btn_base_addr + btn_size},
                '{idx: 6, start_addr: timer_base_addr,  end_addr: timer_base_addr + timer_size}};

   axi4l_interconnect
     #(.Cfg (xbar_cfg))
   u_interconnect
     (.axim,
      .axis,
      .addr_map (AddrMap));

   // --------------------------------------------------------------------------------
   // Memory
   // --------------------------------------------------------------------------------
   axi4l_dpramx32 #(ram_size) u_dpram(.axi(axis[0]));

   // --------------------------------------------------------------------------------
   // SW
   // --------------------------------------------------------------------------------
   wire [31:0] sw_gpio_i = {28'h0000000, sw};

   axi4l_gpio u_sw (.axi(axis[2]), .gpio_i(sw_gpio_i), .gpio_o(), .gpio_en(), .gpio_irq());

   // --------------------------------------------------------------------------------
   // RGB LED
   // --------------------------------------------------------------------------------
   wire  [31:0] ledrgb_gpio_i = {28'h0000000, led};
   logic [31:0] ledrgb_gpio_o;

   for (genvar i = 0; i < 4; i += 1) begin
      assign
        ledrgb[i][2] = ledrgb_gpio_o[3 * i + 2], // R
        ledrgb[i][1] = ledrgb_gpio_o[3 * i + 1], // G
        ledrgb[i][0] = ledrgb_gpio_o[3 * i + 0]; // B
   end

   axi4l_gpio u_ledrgb (.axi(axis[3]), .gpio_i(ledrgb_gpio_i), .gpio_o(ledrgb_gpio_o), .gpio_en(), .gpio_irq());

   // --------------------------------------------------------------------------------
   // LED
   // --------------------------------------------------------------------------------
   wire  [31:0] led_gpio_i = {28'h0000000, led};
   logic [31:0] led_gpio_o;

   assign led = led_gpio_o[3:0];

   axi4l_gpio u_ledg (.axi(axis[4]), .gpio_i(led_gpio_i), .gpio_o(led_gpio_o), .gpio_en(), .gpio_irq());

   // --------------------------------------------------------------------------------
   // BTN
   // --------------------------------------------------------------------------------
   wire [31:0] btn_gpio_i = {28'h0000000, btn};

   axi4l_gpio u_btn (.axi(axis[5]), .gpio_i(btn_gpio_i), .gpio_o(), .gpio_en(), .gpio_irq());

   // --------------------------------------------------------------------------------
   // Timer
   // --------------------------------------------------------------------------------
   axi4l_timer u_timer(.clk, .rst_n, .irq(timer_irq), .axi(axis[6]));
endmodule
