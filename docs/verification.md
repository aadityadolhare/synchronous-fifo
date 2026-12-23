# Reading the FIFO waveform

[Back to the project](../README.md) · [Testbench](../tb/tb_fifo.sv) · [Recorded clock edges](../results/edges.csv)

The default FIFO has 16 slots. An address only needs four bits to select slots 0 through 15. The count needs five bits because it has to represent 16 as well.

That extra bit matters when the write pointer wraps around. At 185 ns the read and write pointers both point to slot 0. They also point to slot 0 after reset. The difference is the number of words waiting.

## One write too many

The testbench writes `0x11` first and follows it with `0x01` through `0x0F`. Here is the end of that sequence.

![Clock, write request, read request, full flag, level and data around the first blocked write.](waveform.png)

| Rising edge | Requests | Level before → after | What changed |
| --- | --- | --- | --- |
| 185 ns | Write `0x0F` | 15 → 16 | Slot 15 fills. The write pointer wraps to 0. |
| 195 ns | Write `0xFF` | 16 → 16 | The write is blocked. Slot 0 still holds `0x11`. |
| 205 ns | Write `0xFF` and read | 16 → 15 | The first word appears on `dout`. Only the read pointer advances. |
| 215 ns | Write `0x40` and read | 15 → 15 | Both transfers succeed. The output becomes `0x01`. |

The last row is one clock beyond the image. The testbench supplies a fresh value at 215 ns. A sender that still needs to deliver `0xFF` must present it again.

The two lines behind this behaviour are in [sync_fifo.v](../rtl/sync_fifo.v).

```verilog
wire put = push && !full;
wire get = pop  && !empty;
```

With reset low, `push` and `pop` are requests. The values of `put` and `get` just before the rising edge tell you which requests the FIFO will accept. In GTKWave, try moving the marker from 204 ns to 206 ns. At 206 ns the flag already reflects the read.

## Reset while full

I added this sequence after the loop that drains the queue. Each call to `step` supplies the write request, read request, input word and reset, in that order.

```systemverilog
for (i=0; i<DEPTH; i=i+1) step(1,0,i,0);
step(0,0,0,1);
step(1,0,8'hA5,0);
step(0,1,0,0);
```

Reset makes the old entries unreachable by clearing the count and both pointers. It doesn't need to erase every memory slot. The useful check is whether the next read returns the new word.

| Edge in the 16-slot run | Action | Level after edge | Output |
| --- | --- | ---: | --- |
| 11,185 ns | Fill the last slot | 16 | `0xE2` held from the previous read |
| 11,195 ns | Reset | 0 | `0x00` |
| 11,205 ns | Write | 1 | `0x00` |
| 11,215 ns | Read | 0 | `0xA5` |

## How the testbench spots a failure

The hardware uses circular pointers. The reference queue in the testbench takes a different approach. It removes the first item and shifts the remaining words down by one. That way, a mistake in the pointer logic is less likely to be repeated in the reference model.

The testbench drives requests on the falling edge. It checks `level`, `full`, `empty` and `dout` one nanosecond after each rising edge. The 10 ns clock period is a simulation setting.

In a separate copy, removing `&& !full` from the write condition let the 17th write through. The first failure appeared at step 19, one nanosecond after the 195 ns edge.

```text
step=19 rst=0 push=1 pop=0 din=ff
expected level=16 full=1 empty=0 dout=00
actual   level=17 full=0 empty=0 dout=00
```

Both outputs still read `00`. Checking only the data output would have missed the failure at that point. The count exposed it immediately. Restoring the full check fixed the failure.

## Reproducing the results

Run `verify.cmd` from Windows Command Prompt or `sh verify.sh` from a shell at the repository root. The scripts create the simulation trace, `build/synthesis.log`, and one JSON netlist per configuration. The first simulation writes the trace. Both report the number of checked cycles.

| Configuration | Directed cycles | Pseudo-random cycles | Total |
| --- | ---: | ---: | ---: |
| 8 bits, 16 slots | 121 | 1,000 | 1,121 |
| 16 bits, 4 slots | 37 | 1,000 | 1,037 |

The fixed seed in the testbench makes the sequence repeatable. The [synthesis results](../results/comparison.csv) come from Yosys 0.72+34 on Windows. The same cell counts and simulation totals were reproduced with Yosys 0.72 through YoWASP and Icarus Verilog 12.0. Cell counts may vary with the tool version and synthesis settings.

The project started with a guided lab interface and reference testbench. I used AI assistance with the Verilog, debugging and documentation. The results here cover simulation and generic synthesis.
