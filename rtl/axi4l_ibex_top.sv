/* RISC-V Ibex core with AXI4-Lite interface */

module axi4l_ibex_top
  import ibex_pkg::*;
   #(parameter ibex_pkg::base_isa_e         BaseIsa                      = ibex_pkg::BaseIsaRV32I,
     parameter bit                          PMPEnable                    = 1'b0,
     parameter int unsigned                 PMPGranularity               = 0,
     parameter int unsigned                 PMPNumRegions                = 4,
     parameter int unsigned                 MHPMCounterNum               = 0,
     parameter int unsigned                 MHPMCounterWidth             = 40,
     parameter ibex_pkg::pmp_cfg_t          PMPRstCfg[PMP_MAX_REGIONS]   = ibex_pkg::PmpCfgRst,
     parameter logic [PMP_ADDR_MSB:0]       PMPRstAddr[PMP_MAX_REGIONS]  = ibex_pkg::PmpAddrRst,
     parameter ibex_pkg::pmp_mseccfg_t      PMPRstMsecCfg                = ibex_pkg::PmpMseccfgRst,
     parameter int unsigned                 CheriotRevBitmapAddrWidth    = 32'd11,
     parameter int unsigned                 CheriotRevBitmapBaseAddr     = 32'h0,
     parameter bit                          RV32E                        = 1'b0,
     parameter rv32m_e                      RV32M                        = RV32MFast,
     parameter rv32b_e                      RV32B                        = RV32BNone,
     parameter rv32zc_e                     RV32ZC                       = RV32ZcaZcbZcmp,
     parameter regfile_e                    RegFile                      = RegFileFF,
     parameter bit                          BranchTargetALU              = 1'b0,
     parameter bit                          WritebackStage               = 1'b0,
     parameter bit                          ICache                       = 1'b0,
     parameter bit                          ICacheECC                    = 1'b0,
     parameter bit                          BranchPredictor              = 1'b0,
     parameter bit                          DbgTriggerEn                 = 1'b0,
     parameter int unsigned                 DbgHwBreakNum                = 1,
     parameter bit                          SecureIbex                   = 1'b0,
     parameter int unsigned                 LockstepOffset               = 1,
     parameter bit                          MemECC                       = SecureIbex,
     parameter int unsigned                 MemDataWidth                 = MemECC ? 32 + 7 : 32,
     parameter bit                          ICacheScramble               = 1'b0,
     parameter int unsigned                 ICacheScrNumPrinceRoundsHalf = 2,
     parameter bit                          ICacheTweakInfection         = SecureIbex,
     parameter lfsr_seed_t                  RndCnstLfsrSeed              = RndCnstLfsrSeedDefault,
     parameter lfsr_perm_t                  RndCnstLfsrPerm              = RndCnstLfsrPermDefault,
     parameter int unsigned                 DmBaseAddr                   = 32'h1A110000,
     parameter int unsigned                 DmAddrMask                   = 32'h00000FFF,
     parameter int unsigned                 DmHaltAddr                   = 32'h1A110800,
     parameter int unsigned                 DmExceptionAddr              = 32'h1A110808,
     /* Default seed and nonce for scrambling */
     parameter logic [SCRAMBLE_KEY_W-1:0]   RndCnstIbexKey               = RndCnstIbexKeyDefault,
     parameter logic [SCRAMBLE_NONCE_W-1:0] RndCnstIbexNonce             = RndCnstIbexNonceDefault,
     /* mvendorid: encoding of manufacturer/provider
      * 0 indicates this field is not implemented. Ibex implementers may wish to set their
      * own JEDEC ID here. */
     parameter logic [31:0]                 CsrMvendorId                 = 32'b0,
     /* mimpid: encoding of processor implementation version
      * 0 indicates this field is not implemented. Ibex implementers may wish to indicate an
      * RTL/netlist version here using their own unique encoding (e.g. 32 bits of the git hash of the
      * implemented commit). */
     parameter logic [31:0]                 CsrMimpId                    = 32'b0)
   (input  logic                         clk,          // Clock signal
    input  logic                         rst_n,        // Active-low asynchronous reset
    axi4l_if.master                      instr_axi,    // AXI4-Lite interface for instruction memory
    axi4l_if.master                      data_axi,     // AXI4-Lite interface for data memory

    input  logic                         test_en,      // Test input, enables clock
    input  prim_ram_1p_pkg::ram_1p_cfg_req_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_tag_i,
    output prim_ram_1p_pkg::ram_1p_cfg_rsp_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_tag_o,
    input  prim_ram_1p_pkg::ram_1p_cfg_req_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_data_i,
    output prim_ram_1p_pkg::ram_1p_cfg_rsp_t [ibex_pkg::IC_NUM_WAYS-1:0] ram_cfg_icache_data_o,

    input  logic [31:0]                  hart_id,      // Hart ID, usually static, can be read from Hardware Thread ID (mhartid) CSR
    input  logic [31:0]                  boot_addr,    // First program counter after reset = boot_addr + 0x80

    /* Interrupt inputs */
    input  logic                         irq_software, // Connected to memory-mapped (inter-processor) interrupt register
    input  logic                         irq_timer,    // Connected to timer module
    input  logic                         irq_external, // Connected to platform-level interrupt controller
    input  logic [14:0]                  irq_fast,     // 15 fast, local interrupts
    input  logic                         irq_nm,       // Non-maskable interrupt (NMI)

    /* Scrambling Interface */
    input  logic                         scramble_key_valid,
    input  logic [SCRAMBLE_KEY_W-1:0]    scramble_key,
    input  logic [SCRAMBLE_NONCE_W-1:0]  scramble_nonce,
    output logic                         scramble_req,

    /* Debug Interface */
    input  logic                         debug_req,
    output crash_dump_t                  crash_dump,
    output logic                         double_fault_seen,

    /* CPU Control Signals */
    input  ibex_mubi_t                   fetch_enable,
    input  ibex_mubi_t                   mcounteren_writable,
    output logic                         alert_minor,
    output logic                         alert_major_internal,
    output logic                         alert_major_bus,
    output logic                         core_sleep,

    /* DFT bypass controls */
    input logic                          scan_rst_n,

    // Lockstep signals
    output ibex_mubi_t                   lockstep_cmp_en,

    // Shadow core data interface outputs
    output logic                         data_req_shadow,
    output logic                         data_we_shadow,
    output logic [3:0]                   data_be_shadow,
    output logic [31:0]                  data_addr_shadow,
    output logic [31:0]                  data_wdata_shadow,
    output logic [6:0]                   data_wdata_intg_shadow,

    // Shadow core instruction interface outputs
    output logic                         instr_req_shadow,
    output logic [31:0]                  instr_addr_shadow);

   core_if instr_core (.rst_n, .clk);
   core_if data_core  (.rst_n, .clk);

`ifdef RVFI
   ibex_top_tracing
`else
     ibex_top
`endif
       #(.BaseIsa                      (BaseIsa),
         .PMPEnable                    (PMPEnable),
         .PMPGranularity               (PMPGranularity),
         .PMPNumRegions                (PMPNumRegions),
         .MHPMCounterNum               (MHPMCounterNum),
         .MHPMCounterWidth             (MHPMCounterWidth),
`ifndef RVFI
         .PMPRstCfg                    (PMPRstCfg),
         .PMPRstAddr                   (PMPRstAddr),
         .PMPRstMsecCfg                (PMPRstMsecCfg),
`endif
         .CheriotRevBitmapAddrWidth    (CheriotRevBitmapAddrWidth),
         .CheriotRevBitmapBaseAddr     (CheriotRevBitmapBaseAddr),
         .RV32E                        (RV32E),
         .RV32M                        (RV32M),
         .RV32B                        (RV32B),
         .RV32ZC                       (RV32ZC),
         .RegFile                      (RegFile),
         .BranchTargetALU              (BranchTargetALU),
         .WritebackStage               (WritebackStage),
         .ICache                       (ICache),
         .ICacheECC                    (ICacheECC),
         .BranchPredictor              (BranchPredictor),
         .DbgTriggerEn                 (DbgTriggerEn),
         .DbgHwBreakNum                (DbgHwBreakNum),
         .SecureIbex                   (SecureIbex),
         .LockstepOffset               (LockstepOffset),
         .MemECC                       (MemECC),
         .MemDataWidth                 (MemDataWidth),
         .ICacheScramble               (ICacheScramble),
`ifndef RVFI
         .ICacheScrNumPrinceRoundsHalf (ICacheScrNumPrinceRoundsHalf),
         .ICacheTweakInfection         (ICacheTweakInfection),
`endif
         .RndCnstLfsrSeed              (RndCnstLfsrSeed),
         .RndCnstLfsrPerm              (RndCnstLfsrPerm),
         .DmBaseAddr                   (DmBaseAddr),
         .DmAddrMask                   (DmAddrMask),
         .DmHaltAddr                   (DmHaltAddr),
         .DmExceptionAddr              (DmExceptionAddr)
`ifndef RVFI
         ,
         .RndCnstIbexKey               (RndCnstIbexKey),
         .RndCnstIbexNonce             (RndCnstIbexNonce),
         .CsrMvendorId                 (CsrMvendorId),
         .CsrMimpId                    (CsrMimpId)
`endif
         )
   inst_ibex_top
     (.clk_i                     (clk),
      .rst_ni                    (rst_n),

      .test_en_i                 (test_en),
      .ram_cfg_icache_tag_i,
      .ram_cfg_icache_tag_o,
      .ram_cfg_icache_data_i,
      .ram_cfg_icache_data_o,

      .cheriot_enable_i          (IbexMuBiOff),
      .cheriot_enable_shadow_i   (IbexMuBiOff),
      .cheriot_enable_cmp_i      (IbexMuBiOff),

      .hart_id_i                 (hart_id),
      .boot_addr_i               (boot_addr),

      .trvk_heap_base_addr_i     ('0),

      .instr_req_o               (instr_core.req),    // Request valid, must stay high until instr_gnt is high for one cycle
      .instr_gnt_i               (instr_core.gnt),    // The other side accepted the request. instr_req may be deasserted in the next cycle.
      .instr_rvalid_i            (instr_core.rvalid), // instr_rdata holds valid data when instr_rvalid is high. This signal will be high for exactly one cycle per request.
      .instr_addr_o              (instr_core.addr),   // Address, word aligned
      .instr_rdata_i             (instr_core.rdata),  // Data read from memory
      .instr_rdata_intg_i        ('0),
      .instr_err_i               (instr_core.err),    // Error response from the bus or the memory: request cannot be handled. High in case of an error.

      .data_req_o                (data_core.req),     // Request valid, must stay high until data_gnt is high for one cycle
      .data_gnt_i                (data_core.gnt),     // The other side accepted the request. data_req may be deasserted in the next cycle.
      .data_rvalid_i             (data_core.rvalid),  // data_rdata holds valid data when data_rvalid is high.
      .data_we_o                 (data_core.we),      // Write Enable, high for writes, low for reads. Sent together with data_req
      .data_be_o                 (data_core.be),      // Byte Enable. Is set for the bytes to write/read, sent together with data_req
      .data_addr_o               (data_core.addr),    // Address, word aligned
      .data_wdata_o              (data_core.wdata),   // Data to be written to memory, sent together with data_req
      .data_wdata_intg_o         (),
      .data_tag_o                (),
      .data_rdata_i              (data_core.rdata),   // Data read from memory
      .data_rdata_intg_i         ('0),
      .data_tag_i                (IbexMuBiOff),
      .data_err_i                (data_core.err),     // Error response from the bus or the memory: request cannot be handled. High in case of an error.

      .trvk_revbm_req_o          (),
      .trvk_revbm_gnt_i          (1'b0),
      .trvk_revbm_rvalid_i       (1'b0),
      .trvk_revbm_addr_o         (),
      .trvk_revbm_rdata_i        ('0),
      .trvk_revbm_rdata_intg_i   ('0),
      .trvk_revbm_err_i          (1'b0),

      .irq_software_i            (irq_software),
      .irq_timer_i               (irq_timer),
      .irq_external_i            (irq_external),
      .irq_fast_i                (irq_fast),
      .irq_nm_i                  (irq_nm),

      .scramble_key_valid_i      (scramble_key_valid),
      .scramble_key_i            (scramble_key),
      .scramble_nonce_i          (scramble_nonce),
      .scramble_req_o            (scramble_req),

      .debug_req_i               (debug_req),
      .crash_dump_o              (crash_dump),
      .double_fault_seen_o       (double_fault_seen),

      .fetch_enable_i            (fetch_enable),
      .mcounteren_writable_i     (mcounteren_writable),
      .alert_minor_o             (alert_minor),
      .alert_major_internal_o    (alert_major_internal),
      .alert_major_bus_o         (alert_major_bus),
      .core_sleep_o              (core_sleep),

      .scan_rst_ni               (scan_rst_n),

      .lockstep_cmp_en_o         (lockstep_cmp_en),

      .data_req_shadow_o         (data_req_shadow),
      .data_we_shadow_o          (data_we_shadow),
      .data_be_shadow_o          (data_be_shadow),
      .data_addr_shadow_o        (data_addr_shadow),
      .data_wdata_shadow_o       (data_wdata_shadow),
      .data_wdata_intg_shadow_o  (data_wdata_intg_shadow),

      .instr_req_shadow_o        (instr_req_shadow),
      .instr_addr_shadow_o       (instr_addr_shadow),

      .trvk_revbm_req_shadow_o   (),
      .trvk_revbm_addr_shadow_o  ());

   /* AXI4-Lite */
   assign
     instr_core.we    = 1'b0,
     instr_core.be    = '0,
     instr_core.wdata = '0;

   core2axi4l instr_core2axi
     (.core  (instr_core),
      .axi   (instr_axi));

   core2axi4l data_core2axi
     (.core  (data_core),
      .axi   (data_axi));
endmodule
