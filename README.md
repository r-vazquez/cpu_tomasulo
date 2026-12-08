# Tomasulo CPU — ModelSim / QuestaSim package

An out-of-order RV32I processor with Tomasulo register renaming. It fetches
instructions in order, renames their registers onto a pool of 64 tags, issues
them to four independent execution units as their operands become available,
and publishes one result per clock on a common data bus — so instructions
complete out of order, in whatever order their results are produced.

The package is self-contained: the RTL, the testbench, the memory images and the
DO files that compile, load and run everything. No project file needs to be
created by hand and no path needs editing.

---

## Quick start

Open ModelSim or QuestaSim, change to this package's `proj_questa` directory,
and run one command:

```tcl
cd {C:/path/to/cpu_tomasulo/proj_questa}
do run.do
```

That single command

1. builds a fresh `work` library,
2. compiles the nine RTL files and the testbench,
3. loads the design with the program, the data and the register file images,
4. puts the key signals on the Wave window, grouped by pipeline stage,
5. runs the test to the end and prints a pass or fail line.

The last line of the transcript is the result:

```
 PASS   40 checks, 0 errors
```

The program sorts ten words of data memory, a bubble sort over words 0 to 4 and
a selection sort over words 5 to 9. The testbench compares the result against a
reference sort it carries out itself, so the pass line means the CPU computed
the right answer and not merely that it ran to the end. The run takes 601
clocks, dispatching 354 instructions and publishing 242 results.

### From a console instead

```
vsim -c -do proj_questa/run_batch.do
```

The same run with no window, for a quick pass or fail check. Both scripts also
work when started from the `cpu_tomasulo` directory instead of `proj_questa`; to
run them from anywhere else, set the root first:

```tcl
set CPU_ROOT {C:/path/to/cpu_tomasulo}
do $CPU_ROOT/proj_questa/run.do
```

### Through the GUI

File → Change Directory → pick `cpu_tomasulo/proj_questa`, then
Tools → Execute Macro → `run.do`. Creating a ModelSim project is not necessary;
`compile.do` builds the library itself.

---

## What is in the package

```
cpu_tomasulo/
  src/                 the design, nine files
    cpu_top.sv           joins the two clusters
    front_end_top.sv     fetch, decode, rename
      i_fetch.sv           instruction fetch queue and I-cache
      dispatch_unit.sv     decoder, register file, RST, TAG FIFO
    back_end_top.sv      issue, execute, common data bus
      issue_queue.sv       integer, multiply and divide queues
      ld_st_queue.sv       load and store queue, in order
      issue_unit.sv        CDB reservation table and arbitration
      exec_units.sv        ALU, multiplier, divider, D-cache
    tb/
      cpu_tb.sv         the verification environment
  mem/
    program.hex         the program, one 128 bit cache line per line
    program_words.hex   the same program, one instruction per line, to read
    data.hex            the data memory image, 256 words
    regfile.hex         the register file image, 32 words
  sw/
    program1_sort.asm   the program in RV32I assembly
    assemble.ps1        the assembler that produced the hex files
  proj_questa/
    run.do              compile, load, waveform, run       <- start here
    run_batch.do        the same with no window
    compile.do          library and compile only
    wave.do             the key signals, grouped
    paths.do            finds the project root
```

---

## The memory images, and how they are loaded

All three images are plain hex, one value per line, and all three are read by
`$readmemh`. None of them is hard-coded in the RTL: `run.do` passes the three
file names in as parameters, so a different program can be run without touching
a source file.

| image | loaded into | format | contents |
|---|---|---|---|
| `program.hex` | I-cache, 64 x 128 | one 128 bit line per text line, four instructions, lowest address in the least significant word | the sort program, 80 instructions in 20 lines |
| `data.hex` | D-cache, 256 x 32 | one 32 bit word per line | `50 10 40 20 30 90 60 100 70 80`, then zeros |
| `regfile.hex` | register file, 32 x 32 | one 32 bit word per line | `0 1 2 ... 31`, the precondition the program needs |

The register file image is a precondition of the program, not a convenience:
the program builds its constants out of the registers, for example
`add x31, x4, x0` to get the word size 4 into `x31`. The images are applied on
reset, so a reset part-way through a simulation restarts the program from the
same starting state.

To change the program, edit `sw/program1_sort.asm` and re-assemble:

```powershell
powershell -ExecutionPolicy Bypass -File sw\assemble.ps1
```

The assembler covers the subset the CPU decodes — `add sub and or xor slt mul
div`, `addi slti andi ori xori`, `lw sw`, `beq bne`, `jal`, `nop` — takes
labels rather than raw branch offsets, and writes both hex files into `mem/`.

---

## The waveform

`wave.do` is loaded by `run.do` and holds only the signals worth watching,
grouped in the order the pipeline uses them:

| group | signals | what it tells you |
|---|---|---|
| CLOCK AND RESET | `clk`, `rst_n` | — |
| FETCH | `ifetch_pc`, `ifetch_instruction`, `ifetch_empty_flag`, `dispatch_ren` | which instruction is at the head of the queue and whether it was taken |
| RENAMED OPERANDS | `dispatch_rs1_*`, `dispatch_rs2_*`, `dispatch_rd_tag` | the value, or the tag that will produce it, for each source, and the tag given to the destination |
| ISSUE QUEUE SELECT | `dispatch_en_*`, `dispatch_opcode`, `dispatch_opcode_ld_st`, `dispatch_imm_ld_st` | which queue the instruction went to, and what it will do there. `dispatch_opcode_ld_st` is 1 for a load, 0 for a store |
| BACK PRESSURE | `issueque_full_*` | which queue is refusing work, the reason dispatch stalls |
| COMMON DATA BUS | `cdb_valid`, `cdb_tag`, `cdb_data`, `cdb_branch`, `cdb_branch_taken` | the one result published this clock, and whether it resolved a branch |
| PROGRESS | `dispatch_count`, `retire_count`, `program_done`, `c1_fail_hits`, `c2_fail_hits` | how far the program has got, and whether a checker trapped |

To reload the waveform by hand after a `vsim`, `do wave.do`. To see a single
loop iteration clearly, zoom to a few hundred nanoseconds anywhere after
`t=100 ns`; `wave zoom full` frames the whole run.

---

## Requirements

ModelSim or QuestaSim with SystemVerilog support. Developed and tested on
**Questa Intel Starter FPGA Edition-64, 2024.3**, which ships with Intel Quartus
Prime Lite 24.1. The design uses no vendor primitives and no external libraries,
so any SystemVerilog-capable version should work.

Simulate with `-voptargs=+acc`. Without it `vopt` optimizes away the internal
signals the waveform and the testbench's hierarchical checks refer to, and the
design will not load. `run.do` passes it for you.
