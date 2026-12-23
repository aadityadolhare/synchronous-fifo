# Synchronous FIFO in Verilog

I built this FIFO to learn how a digital circuit keeps data in order when the sender and receiver work at different rates. Both sides use the same clock. The sender can write a word on one cycle and the receiver can pick it up several cycles later.

[Verilog source](rtl/sync_fifo.v) · [Testbench](tb/tb_fifo.sv) · [Project brief (PDF)](docs/FIFO_Project_Brief.pdf)

## Can a read make room for a write on the same clock edge?

I checked this in GTKWave by filling all 16 slots and requesting a read and a write together.

![Simulation from 180 to 210 ns. The level reaches 16, holds through an extra write, then drops to 15 on the first read.](docs/waveform.png)

**If the FIFO starts the cycle full, the write has to wait.** At **205 ns**, both requests are high. The FIFO returns the oldest byte, `0x11`, and rejects the incoming `0xFF`. The sender needs to try again.

The key is where you look on the waveform. Just **before** the rising edge, `full` is still high. Just **after** it, the read has freed one slot. That's why `full` goes low and `level` changes from `10` to `0F` in hexadecimal, or 16 to 15 in decimal.

[Walk through the waveform and the reset test](docs/verification.md)

## How it works

The [Verilog module](rtl/sync_fifo.v) keeps the data in a circular array. The write pointer selects the next slot to fill. After a read, the read pointer advances and the remaining words stay in their slots.

![Write and read controls use the level counter to decide which requests to accept. Separate pointers address the same memory.](docs/architecture.png)

`WIDTH` sets the number of bits per word. `DEPTH` sets the number of slots and must be a power of two, at least 2. The default is 16 slots of 8 bits each.

| State before the rising edge | Push only | Pop only | Both requested |
| --- | --- | --- | --- |
| Empty | Write | Ignore | Write only |
| Partly filled | Write | Read | Read and write |
| Full | Ignore | Read | Read only |

An accepted read updates `dout`. Otherwise it holds the last value. Holding `rst` high clears the output, pointers and count on the next rising edge, even if a request is pending.

## Run the project

The [testbench](tb/tb_fifo.sv) uses Icarus Verilog and the [synthesis script](scripts/synth.ys) uses Yosys. Both are included in OSS CAD Suite. Run the command for your system from the repository root with the tools on your PATH.

| Environment | Command |
| --- | --- |
| Windows Command Prompt with OSS CAD Suite active | `verify.cmd` |
| Linux or macOS shell | `sh verify.sh` |

To inspect the 16-slot run, open `gtkwave build/fifo.vcd`. In `tb_fifo`, select `dut` and add `clk`, `push`, `pop`, `full`, `level`, `din` and `dout`. Zoom to 180–210 ns to reproduce the example above.

## Results

| Word width | Slots | Capacity | Checked cycles | Generic cells | Yosys checks |
| --- | ---: | ---: | ---: | ---: | --- |
| 8 bits | 16 | 16 bytes | 1,121 | [451](results/w8_d16.txt) | Passed |
| 16 bits | 4 | 8 bytes | 1,037 | [164](results/w16_d4.txt) | Passed |

Both configurations passed, including 1,000 repeatable pseudo-random cycles each. I also added a test that resets a full FIFO and checks the first word read back after reset.

The second FIFO holds half as much data. The cell counts describe these two configurations under generic synthesis. Measuring area, power or clock speed would require a target device.

[Simulation output](results/simulation.txt) · [Synthesis comparison (CSV)](results/comparison.csv)
