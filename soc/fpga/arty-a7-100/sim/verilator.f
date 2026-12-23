+libext+.sv

+incdir+../../../../common_cells/include
-y ../../../../common_cells/src
-y ../../../../common_cells/src/deprecated
../../../../common_cells/src/cc_pkg.sv
../../../../common_cells/src/cc_cdc_reset_ctrlr.sv
../../../../common_cells/src/cc_cdc_4phase.sv

+incdir+../../../../axi/include
-y ../../../../axi/src
../../../../axi/src/axi_pkg.sv
-v ../../../../axi/src/axi_intf.sv
-v ../../../../axi/src/axi_lite_xbar.sv

-y ../../../../tech_cells_generic/src/rtl
../../../../tech_cells_generic/src/rtl/tc_clk.sv

-y ../../../../ibex/vendor/lowrisc_ip/ip/prim/rtl
-y ../../../../ibex/vendor/lowrisc_ip/ip/prim_generic/rtl
+incdir+../../../../ibex/vendor/lowrisc_ip/dv/sv/dv_utils
../../../../ibex/vendor/lowrisc_ip/ip/prim/rtl/prim_cipher_pkg.sv
../../../../ibex/vendor/lowrisc_ip/ip/prim/rtl/prim_count_pkg.sv
../../../../ibex/vendor/lowrisc_ip/ip/prim/rtl/prim_mubi_pkg.sv
../../../../ibex/vendor/lowrisc_ip/ip/prim/rtl/prim_secded_pkg.sv
../../../../ibex/vendor/lowrisc_ip/ip/prim/rtl/prim_util_pkg.sv
../../../../ibex/vendor/lowrisc_ip/ip/prim_generic/rtl/prim_ram_1p_pkg.sv

../../../../ibex/rtl/ibex_pkg.sv
../../../../ibex/rtl/ibex_cheriot_pkg.sv
../../../../ibex/rtl/ibex_alu.sv
../../../../ibex/rtl/ibex_branch_predict.sv
../../../../ibex/rtl/ibex_cheriot_ex.sv
../../../../ibex/rtl/ibex_compressed_decoder.sv
../../../../ibex/rtl/ibex_controller.sv
../../../../ibex/rtl/ibex_counter.sv
../../../../ibex/rtl/ibex_cs_registers.sv
../../../../ibex/rtl/ibex_csr.sv
../../../../ibex/rtl/ibex_decoder.sv
../../../../ibex/rtl/ibex_dummy_instr.sv
../../../../ibex/rtl/ibex_ex_block.sv
../../../../ibex/rtl/ibex_fetch_fifo.sv
../../../../ibex/rtl/ibex_icache.sv
../../../../ibex/rtl/ibex_id_stage.sv
../../../../ibex/rtl/ibex_if_stage.sv
../../../../ibex/rtl/ibex_load_store_unit.sv
../../../../ibex/rtl/ibex_lockstep.sv
../../../../ibex/rtl/ibex_multdiv_fast.sv
../../../../ibex/rtl/ibex_multdiv_slow.sv
../../../../ibex/rtl/ibex_pmp.sv
../../../../ibex/rtl/ibex_prefetch_buffer.sv
../../../../ibex/rtl/ibex_register_file_ff.sv
../../../../ibex/rtl/ibex_register_file_fpga.sv
../../../../ibex/rtl/ibex_register_file_latch.sv
../../../../ibex/rtl/ibex_wb_stage.sv
../../../../ibex/rtl/ibex_core.sv
../../../../ibex/rtl/ibex_top.sv
../../../../ibex/rtl/ibex_tracer.sv
../../../../ibex/rtl/ibex_tracer_pkg.sv
../../../../ibex/rtl/ibex_top_tracing.sv

../../../../riscv-dbg/src/dm_pkg.sv
../../../../riscv-dbg/src/dm_csrs.sv
../../../../riscv-dbg/src/dm_mem.sv
../../../../riscv-dbg/src/dm_obi_top.sv
../../../../riscv-dbg/src/dm_sba.sv
../../../../riscv-dbg/src/dm_top.sv
../../../../riscv-dbg/src/dmi_cdc.sv
../../../../riscv-dbg/src/dmi_intf.sv
//../../../../riscv-dbg/src/dmi_bscane_tap.sv
../../../../riscv-dbg/src/dmi_jtag_tap.sv
../../../../riscv-dbg/src/dmi_jtag.sv
../../../../riscv-dbg/debug_rom/debug_rom_one_scratch.sv
../../../../riscv-dbg/debug_rom/debug_rom.sv

../../../../rtl/axi4l_pkg.sv
../../../../rtl/core_if.sv
../../../../rtl/core2axi4l.sv
../../../../rtl/axi4l2core.sv
../../../../rtl/axi4l_dm_top.sv
../../../../rtl/axi4l_if.sv
../../../../rtl/axi4l_ibex_top.sv

../../../../soc/fpga/arty-a7-100/lib/verilog/BSCANE2.sv
../../../../soc/fpga/arty-a7-100/lib/verilog/clkgen_50mhz.sv
../../../../soc/fpga/arty-a7-100/rtl/axi4l_dpramx32.sv
../../../../soc/fpga/arty-a7-100/rtl/axi4l_gpio.sv
../../../../soc/fpga/arty-a7-100/rtl/axi4l_interconnect.sv
../../../../soc/fpga/arty-a7-100/rtl/axi4l_timer.sv
../../../../soc/fpga/arty-a7-100/rtl/crg.sv
../../../../soc/fpga/arty-a7-100/rtl/dpramx32.sv
../../../../soc/fpga/arty-a7-100/rtl/sync_data.sv
../../../../soc/fpga/arty-a7-100/rtl/sync_reset.sv
../../../../soc/fpga/arty-a7-100/rtl/ibex_soc.sv
