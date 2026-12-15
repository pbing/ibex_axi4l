verilator --lint-only \
          --top-module ibex_soc \
          +define+RVFI \
          -Wno-REDEFMACRO \
          -Wno-UNOPTFLAT \
          -F ../sim/verilator.f $@
