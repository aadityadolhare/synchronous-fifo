@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist build mkdir build
iverilog -g2012 -Wall -s tb_fifo -o build/w8_d16.vvp rtl/sync_fifo.v tb/tb_fifo.sv || exit /b 1
vvp build/w8_d16.vvp || exit /b 1
iverilog -g2012 -Wall -s tb_fifo -Ptb_fifo.WIDTH=16 -Ptb_fifo.DEPTH=4 -o build/w16_d4.vvp rtl/sync_fifo.v tb/tb_fifo.sv || exit /b 1
vvp build/w16_d4.vvp || exit /b 1
yosys -ql build/synthesis.log -s scripts/synth.ys || exit /b 1
echo Synthesis complete. See build\synthesis.log for both configurations.
