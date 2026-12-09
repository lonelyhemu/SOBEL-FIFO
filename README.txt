E13 streaming Sobel pipeline - reproducibility package
design.sv  : E13 RTL (sobel3x3, axis_fifo, axis_slave, top)
tb.sv      : E08 testbench (8 stalled configurations) + 4 always-ready baselines (cases 8-11)
run.ys     : Yosys script (read_verilog -sv; synth -top top; stat -top top -width)
results.txt: simulation output (Icarus Verilog -g2012)
Run: iverilog -g2012 -o sim design.sv tb.sv && vvp sim
