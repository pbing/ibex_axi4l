verilator --binary -o sim_main \
          --timescale 1ns/1ns \
          -CFLAGS -std=c++20 \
          --trace-fst --trace-structs \
          --top-module tb \
          -Wno-fatal -Wno-lint \
          -Wno-REDEFMACRO -Wno-UNOPTFLAT -Wno-WIDTHEXPAND -Wno-WIDTHCONCAT -Wno-MULTIDRIVEN \
          -F ../verilator.f \
          +define+INIT_RAM +define+USE_TRACER +define+RVFI \
          src/tb.sv
