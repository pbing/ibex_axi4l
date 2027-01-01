/* Simple simulation model for Verilator */

module clkgen_25mhz
  (output logic clk_out1,
   input  logic clk_in1);

   logic [1:0] counter;

   initial
     counter <= 0;

   always @(posedge clk_in1)
     counter <= counter + 1;

   assign clk_out1 = counter[1];
endmodule
