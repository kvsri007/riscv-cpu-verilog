# 32-bit RISC-V-Style CPU in Verilog

A custom 32-bit, single-cycle RISC-V-style CPU implemented in Verilog, with a C-based 4×4 Sudoku solver used as a software benchmark.

The project compiles the Sudoku program for the RISC-V target, loads the generated machine code into the CPU's instruction memory, runs the design in Icarus Verilog, and checks whether the CPU produces a valid Sudoku solution.

## Project structure

```text
cpu_v0/
├── alu/
│   ├── alu.v
│   ├── alu_control.v
│   ├── brent_kung.v
│   └── imm_gen.v
├── compiler/
│   └── compile.py
├── cpu/
│   ├── clock.v
│   ├── cpu.v
│   └── pc.v
├── cu/
│   └── main_decoder.v
├── mu/
│   ├── data_mem.v
│   ├── instr_mem.v
│   └── register.v
├── software/
│   └── sudoku.c
├── tb/
│   └── cpu_tb.v
├── output/                 # Generated benchmark files (not tracked)
├── main.py                 # Benchmark runner
└── README.md
```

## Features

- 32-bit, single-cycle RISC-V-style CPU.
- Verilog implementation with separate ALU, control, CPU, and memory modules.
- Brent–Kung adder used in the ALU.
- C program compiled to target machine code and loaded using `$readmemh`.
- Randomized 4×4 Sudoku puzzle generation from a known valid solution.
- Five benchmark runs by default.
- Automated output checks for CPU status, Sudoku clues, rows, columns, and 2×2 boxes.
- Per-run simulation logs and a combined benchmark summary.

## Requirements

Install the following tools and make sure they are available from your terminal:

- Python 3
- Icarus Verilog (`iverilog` and `vvp`)
- A RISC-V bare-metal GCC toolchain providing:
  - `riscv-none-elf-gcc`
  - `riscv-none-elf-objcopy`
  - `riscv-none-elf-objdump`

The compiler script may use tool names or paths configured in `compiler/compile.py`. Ensure those match your local installation.

## Run the benchmark

Open a terminal in the project root (`cpu_v0`) and run:

```bash
python main.py
```

The benchmark runner will:

1. Generate a Sudoku puzzle.
2. Compile the C Sudoku solver into machine code.
3. Compile the Verilog CPU and testbench.
4. Run the CPU simulation for each generated puzzle.
5. Validate the resulting Sudoku grid.
6. Save per-run logs and a summary report in `output/`.

The number of test cases can be changed through `TOTAL_RUNS` in `main.py`.

## Output

Generated files are written under `output/`, including:

- Per-run puzzle and expected-solution files.
- Compiled program artifacts.
- Simulation logs.
- `output_summary.txt` with benchmark results.

The `output/` directory is excluded from Git because these files are generated when the benchmark is run.

## Understanding the timing results

The benchmark reports CPU cycle counts and Icarus Verilog simulation runtime.

If the script also reports an estimated hardware execution time, that value is calculated from:

\[
T_{\mathrm{exec}} = \frac{N_{\mathrm{cycles}}}{f_{\mathrm{clock}}}
\]

The result depends on the clock frequency configured in the script. Unless that frequency comes from synthesis and static timing analysis for a specified target technology, treat the hardware execution time as an estimate—not a measured hardware result.

Icarus Verilog simulation runtime is host-computer simulation time; it is not the CPU's hardware execution time.

## Current scope

This is an actively developed CPU project. The implemented instruction set is the subset supported by the current RTL and compiler output. Check the decoder, ALU control, and CPU implementation before assuming support for the complete RV32I specification.

## License

Add a license file if you intend to publish the project for reuse. Until a license is added, the repository should not be assumed to grant others permission to reuse the code.
