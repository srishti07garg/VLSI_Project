Part III - Verilog and FPGA implementation
==========================================

Design files
  cla4.v          4-bit carry-lookahead adder (cla4) and registered version (cla4_reg)
  simd8.v         carry-gating cell, SIMD 8-bit adder and registered version (simd8_reg)

Testbenches (Icarus Verilog)
  tb_cla4.v       4-bit CLA: exhaustive (512 vectors) + clocked test
  tb_simd8.v      SIMD adder: exhaustive (both modes) + clocked + mode-1 isolation test
  tb_add_cla4.v   add two chosen numbers on the CLA   (+A= +B= +CIN=)
  tb_add_simd8.v  add two chosen numbers on the SIMD adder (+A= +B= +CIN= +MODE=)
  *.gtkw          GTKWave view files for each testbench

FPGA (Basys 3, Vivado)
  top_cla4.v      top module for the 4-bit CLA
  top_simd8.v     top module for the SIMD adder
  fpga_common.v   clock-enable tick, button debounce/toggle, 7-segment driver
  basys3.xdc      pin constraints

Simulation commands
  iverilog -o tb_cla4 tb_cla4.v cla4.v
  vvp tb_cla4
  gtkwave tb_cla4.vcd tb_cla4.gtkw

  iverilog -o tb_simd8 tb_simd8.v simd8.v cla4.v
  vvp tb_simd8
  gtkwave tb_simd8.vcd tb_simd8.gtkw

  iverilog -o tb_add_cla4 tb_add_cla4.v cla4.v
  vvp tb_add_cla4 +A=12 +B=14

  iverilog -o tb_add_simd8 tb_add_simd8.v simd8.v cla4.v
  vvp tb_add_simd8 +A=200 +B=100
  vvp tb_add_simd8 +A=255 +B=1 +MODE=1

Vivado
  4-bit CLA : top_cla4.v, cla4.v, fpga_common.v + basys3.xdc, top = top_cla4
  SIMD adder: top_simd8.v, simd8.v, cla4.v, fpga_common.v + basys3.xdc, top = top_simd8
