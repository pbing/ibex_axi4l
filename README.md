# ibex_axi4l
[RISC-V Ibex](https://ibex-core.readthedocs.io/en/latest/index.html) core with AXI4-Lite interface.

## Design
The instruction and data memory interfaces are converted to AXI4-Lite.

## Status
- simulated with Verilator
- FPGA proven
  - debugging via BSCANE2 (FPGA implementation)
  - debugging via JTAG (simulation)

## Linting with Verilator
```shell
cd soc/fpga/arty-a7-100/lint
./lint.sh
```

## Simulation with Verilator
```shell
cd soc/fpga/arty-a7-100/sim/default
./use.sh ../../sw/nettle-aes/nettle-aes.vmem
./build.sh
./sim.sh
less trace_core_00000000.log
gtkwave dump.fst
```

## Openocd
### Via BSCANE2
Start `openocd`
```shell
arty-a7-100/util% openocd -f arty-a7-openocd-cfg.tcl 
Open On-Chip Debugger 0.12.0
Licensed under GNU GPL v2
For bug reports, read
	http://openocd.org/doc/doxygen/bugs.html
force hard breakpoints
Info : ftdi: if you experience problems at higher adapter clocks, try the command "ftdi tdo_sample_edge falling"
Info : clock speed 10000 kHz
Info : JTAG tap: riscv.cpu tap/device found: 0x13631093 (mfg: 0x049 (Xilinx), part: 0x3631, ver: 0x1)
Info : datacount=2 progbufsize=8
Info : Examined RISC-V core; found 1 harts
Info :  hart 0: XLEN=32, misa=0x40101104
Info : starting gdb server for riscv.cpu on 3333
Info : Listening on port 3333 for gdb connections
Info : Listening on port 6666 for tcl connections
Info : Listening on port 4444 for telnet connections
```

## Debugging with GDB
```shell
sw/led% riscv32-unknown-elf-gdb -ex "target extended-remote localhost:3333" <executable-file>
GNU gdb (crosstool-NG 1.26.0_rc1) 13.2
Copyright (C) 2023 Free Software Foundation, Inc.
License GPLv3+: GNU GPL version 3 or later <http://gnu.org/licenses/gpl.html>
This is free software: you are free to change and redistribute it.
There is NO WARRANTY, to the extent permitted by law.
Type "show copying" and "show warranty" for details.
This GDB was configured as "--host=x86_64-build_pc-linux-gnu --target=riscv32-unknown-elf".
Type "show configuration" for configuration details.
For bug reporting instructions, please see:
<toolchains@lowrisc.org>.
Find the GDB manual and other documentation resources online at:
    <http://www.gnu.org/software/gdb/documentation/>.

For help, type "help".
Type "apropos word" to search for commands related to "word"...
Reading symbols from led.elf...
Remote debugging using localhost:3333
```

## Ibex memory control vs. AXI4-Lite bus
![Ibex to AXI4-Lite timing diagram](/doc/wavedrom.svg)

## AXI-Lite crossbar
The [AXI-Lite fully-connected crossbar](https://github.com/pulp-platform/axi/blob/master/doc/axi_lite_xbar.md)
can be configured as 
- combinational crossbar with zero latency
- registered crossbar with additional latency cycles.

### Interconnect with combinational crossbar
Configuration: `FallThrough=1'b1` and `Latency=NO_LATENCY`.

The combinational crossbar has the lowest latency but long combinational paths.
This can lead to a decrease of the maximum clock frequency.

An instruction cache does not improve the performance by a large amount.

#### Timing without ICACHE
| Program    | Cycles | Instructions | CPI  |
|------------|--------|--------------|------|
| crc\_32    | 37072  | 23689        | 1.56 |
| nettle-aes | 96894  | 64380        | 1.51 |
| geom. mean |        |              | 1.53 |

#### Timing with ICACHE
| Program    | Cycles | Instructions | CPI  |
|------------|--------|--------------|------|
| crc\_32    | 35044  | 23689        | 1.48 |
| nettle-aes | 87819  | 64380        | 1.36 |
| geom. mean |        |              | 1.42 |

### Interconnect with registered crossbar
Configuration: `FallThrough=1'b0` and `Latency=CUT_ALL_PORTS`.

The crossbar can be configured with spill-registers. The recommenation
is `CUT_ALL_AX` but only `CUT_ALL_PORTS` is working with this design.

#### Timing without ICACHE
| Program    | Cycles | Instructions | CPI  |
|------------|--------|--------------|------|
| crc\_32    | 78338  | 23689        | 3.31 |
| nettle-aes | 218874 | 64380        | 3.40 |
| geom. mean |        |              | 3.35 |

#### Timing with ICACHE
| Program    | Cycles | Instructions | CPI  |
|------------|--------|--------------|------|
| crc\_32    | 48583  | 23689        | 2.05 |
| nettle-aes | 151415 | 64380        | 2.35 |
| geom. mean |        |              | 2.20 |


## FPGA Implementation
Implementation was done with an [Arty A7-100T](https://digilent.com/shop/arty-a7-100t-artix-7-fpga-development-board/).

Two variants were implemented. The clock for the SOC was 25 MHz.

| Interconnect  | ICache | FallThrough | LatencyMode     | LUT   | LUT RAM | Registers | WNS     |
|---------------|--------|-------------|-----------------|-------|---------|-----------|---------|
| combinational | 1'b0   | 1'b1        | NO\_LATENCY     | 8673  | 44      | 4476      | 3.6 ns  |
| registered    | 1'b1   | 1'b0        | CUT\_ALL\_PORTS | 10633 | 732     | 6818      | 16.8 ns |

The worst negative slack (WNS) of the registered interconnect is large enough to increase the clock frequency to about 40 MHz
at the trade-off of an increased resource usage of the FPGA.
    
## Recources
- Gisselquist Technology LLC, [Using a formal property file to verify an AXI-lite peripheral](https://zipcpu.com/formal/2018/12/28/axilite.html).
- Gisselquist Technology LLC, [Building a custom yet functional AXI-lite slave](https://zipcpu.com/blog/2019/01/12/demoaxilite.html).
