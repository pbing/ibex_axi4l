module tb;
   timeunit 1ns/1ns;
   realtime tclk = 1s / 100.0e6;

   logic            clk100mhz;
   logic            ck_rst_n;

   logic [3:0]      sw;
   logic [3:0][2:0] ledrgb;
   logic [3:0]      led;
   logic [3:0]      btn;

   logic            tck;
   logic            trst_n;
   logic            tms;
   logic            tdi;
   logic            tdo;

   /*
    AXI-Lite crossbar parameters:
    
    | Parameter   | combinational       | registered             |
    |-------------|---------------------|------------------------|
    | FallThrough | 1'b1                | 1'b0                   |
    | LatencyMode | axi_pkg::NO_LATENCY | axi_pkg::CUT_ALL_PORTS |
    */
   ibex_soc
     #(.ICache      (1'b0),
       .FallThrough (1'b1),
       .LatencyMode (axi_pkg::NO_LATENCY))
   dut(.*);

   always #(tclk / 2) clk100mhz = ~clk100mhz;

   initial begin
      $timeformat(-9, 0, " ns");
      $dumpfile("dump.fst");
      $dumpvars();

      clk100mhz = 1'b0;
      ck_rst_n  = 1'b1;
      sw        = 4'b0001;
      btn       = 4'b0000;

      #50ns;
      ck_rst_n = 1'b0;
      #250ns;
      ck_rst_n = 1'b1;
   end

   initial begin
      #1ms;
      btn = 4'b0001;
      #1.1ms;
      btn = 4'b0000;
   end

   initial begin
      #6ms;
      $finish;
   end
endmodule
