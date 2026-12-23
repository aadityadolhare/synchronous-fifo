#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
iverilog -g2012 -Wall -s tb_fifo -o build/w8_d16.vvp rtl/sync_fifo.v tb/tb_fifo.sv
vvp build/w8_d16.vvp
iverilog -g2012 -Wall -s tb_fifo -Ptb_fifo.WIDTH=16 -Ptb_fifo.DEPTH=4 -o build/w16_d4.vvp rtl/sync_fifo.v tb/tb_fifo.sv
vvp build/w16_d4.vvp
yosys -ql build/synthesis.log -s scripts/synth.ys
echo 'Synthesis complete. See build/synthesis.log for both configurations.'
