
import random
import subprocess
import time
import re
import sys
import shutil
from pathlib import Path

BASE = Path(__file__).resolve().parent

ALU = BASE / "alu"
CPU = BASE / "cpu"
MU = BASE / "mu"
CU = BASE / "cu"
TB = BASE / "tb"
SOFTWARE = BASE / "software"
COMPILER = BASE / "compiler"
OUTPUT = BASE / "output"

TOTAL_RUNS = 5
TARGET_CLOCK_MHZ = 50.0  # Assumed clock; replace with timing-analysis result

SOLUTION = [
    1, 2, 3, 4,
    3, 4, 1, 2,
    2, 1, 4, 3,
    4, 3, 2, 1
]


# --------------------------------------------------
# SUDOKU GENERATION
# --------------------------------------------------

def generate_sudoku():
    puzzle = SOLUTION.copy()
    positions = list(range(16))
    random.shuffle(positions)

    for pos in positions[:8]:
        puzzle[pos] = 0

    return puzzle


def display_grid(grid):
    for r in range(4):
        print("  ", grid[r * 4:r * 4 + 4])


def generate_files(puzzle, run_dir):

    run_dir.mkdir(parents=True, exist_ok=True)

    with (run_dir / "puzzle.hex").open("w") as f:
        for value in puzzle:
            encoded = value + 9 if value else 0
            f.write(f"{encoded:02x}\n")

    with (run_dir / "expected.txt").open("w") as f:
        f.write(" ".join(map(str, SOLUTION)))

    with (run_dir / "puzzle.txt").open("w") as f:
        f.write(" ".join(map(str, puzzle)))


# --------------------------------------------------
# C COMPILATION
# --------------------------------------------------

def compile_program():

    print("\n[COMPILER] Compiling Sudoku software...")

    start = time.perf_counter()

    subprocess.run([
        sys.executable,
        str(COMPILER / "compile.py"),
        str(SOFTWARE / "sudoku.c"),
        str(OUTPUT)
    ], check=True)

    elapsed = time.perf_counter() - start

    print(f"[COMPILER] Compilation time: {elapsed:.4f} seconds")

    return elapsed


def copy_program_files(run_dir):

    files = [
        "program.hex",
        "program.elf",
        "program.bin",
        "program.dis"
    ]

    for filename in files:
        source = OUTPUT / filename

        if source.exists():
            shutil.copy2(source, run_dir / filename)


# --------------------------------------------------
# VERILOG COMPILATION
# --------------------------------------------------

def compile_verilog():

    print("\n[VERILOG] Compiling CPU and testbench...")

    executable = OUTPUT / "cpu_sim"

    command = [
        "iverilog",
        "-g2012",
        "-I", str(CPU),
        "-I", str(ALU),
        "-I", str(MU),
        "-I", str(CU),
        "-o", str(executable),
        str(TB / "cpu_tb.v")
    ]

    start = time.perf_counter()

    subprocess.run(command, cwd=OUTPUT, check=True)

    elapsed = time.perf_counter() - start

    print("[VERILOG] Compilation successful.")

    return executable, elapsed


# --------------------------------------------------
# CPU SIMULATION
# --------------------------------------------------

def run_verilog(executable, run_dir):

    print("\n[CPU] Starting simulation...\n")

    start = time.perf_counter()

    process = subprocess.Popen(
        ["vvp", str(executable)],
        cwd=run_dir,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1
    )

    lines = []

    for line in process.stdout:
        print(line, end="", flush=True)
        lines.append(line)

    process.wait()

    elapsed = time.perf_counter() - start

    output = "".join(lines)

    # Save complete console output
    with (run_dir / "simulation.log").open("w") as f:
        f.write(output)

    if process.returncode != 0:
        raise RuntimeError(
            f"Verilog simulation failed with exit code {process.returncode}"
        )

    return output, elapsed


# --------------------------------------------------
# SUDOKU VERIFICATION
# --------------------------------------------------

def verify(output, puzzle):

    print("\n[VERIFY] Checking CPU result...")

    status = re.search(r"STATUS=([0-9a-fA-F]+)", output)
    grid_line = re.search(r"GRID=([0-9\s]+)", output)
    cycle_line = re.search(r"Cycles\s*=\s*(\d+)", output)

    if not status or not grid_line or not cycle_line:
        return False, None, None, "Incomplete simulation output"

    status_value = int(status.group(1), 16)
    cycles = int(cycle_line.group(1))

    if status_value != 0xA5:
        return False, cycles, None, f"CPU status was 0x{status_value:02X}"

    grid = [int(x) for x in grid_line.group(1).split()]

    if len(grid) != 16:
        return False, cycles, grid, "Incorrect grid size"

    # Check original clues
    for i in range(16):
        if puzzle[i] != 0 and grid[i] != puzzle[i]:
            return False, cycles, grid, "Original clue changed"

    # Check rows
    for r in range(4):
        if sorted(grid[r * 4:r * 4 + 4]) != [1, 2, 3, 4]:
            return False, cycles, grid, "Invalid row"

    # Check columns
    for c in range(4):
        column = [grid[r * 4 + c] for r in range(4)]

        if sorted(column) != [1, 2, 3, 4]:
            return False, cycles, grid, "Invalid column"

    # Check 2x2 boxes
    for br in range(0, 4, 2):
        for bc in range(0, 4, 2):

            box = [
                grid[(br + r) * 4 + bc + c]
                for r in range(2)
                for c in range(2)
            ]

            if sorted(box) != [1, 2, 3, 4]:
                return False, cycles, grid, "Invalid 2x2 box"

    print("[PASS] Sudoku solution is valid.")

    return True, cycles, grid, "PASSED"


# --------------------------------------------------
# ONE BENCHMARK RUN
# --------------------------------------------------

def benchmark_run(run_number, executable):

    run_name = f"run_{run_number:02d}"
    run_dir = OUTPUT / run_name

    print("\n")
    print("=" * 55)
    print(f"             BENCHMARK RUN {run_number}/{TOTAL_RUNS}")
    print("=" * 55)

    run_start = time.perf_counter()

    result = {
        "run": run_number,
        "valid": False,
        "cycles": None,
        "simulation_time": None,
        "hardware_time_us": None,
        "total_time": None,
        "grid": None,
        "error": ""
    }

    try:
        # Generate puzzle
        print("\n[1] Generating Sudoku...")

        puzzle = generate_sudoku()

        display_grid(puzzle)

        generate_files(puzzle, run_dir)

        # Copy the already compiled program
        copy_program_files(run_dir)

        # Run CPU
        print("\n[2] Running Verilog simulation...")

        sim_output, sim_time = run_verilog(executable, run_dir)

        result["simulation_time"] = sim_time

        # Verify
        print("\n[3] Verifying solution...")

        valid, cycles, grid, message = verify(sim_output, puzzle)

        result["valid"] = valid
        result["cycles"] = cycles
        if cycles is not None:
            result["hardware_time_us"] = cycles / TARGET_CLOCK_MHZ
        result["grid"] = grid
        result["error"] = message

    except Exception as e:

        result["error"] = str(e)

        print(f"\n[ERROR] Run {run_number} failed: {e}")

    finally:

        result["total_time"] = time.perf_counter() - run_start

    print("\n[RUN RESULT]")
    print(f"Run number        : {run_number}")
    print(f"Cycles            : {result['cycles']}")
    print(f"Simulation time   : {result['simulation_time']}")
    print(f"Estimated HW time : {result['hardware_time_us']:.4f} us" if result["hardware_time_us"] is not None else "Estimated HW time : N/A")
    print(f"Total run time    : {result['total_time']:.4f} seconds")
    print(f"Validation        : {'PASSED' if result['valid'] else 'FAILED'}")

    return result


# --------------------------------------------------
# SUMMARY REPORT
# --------------------------------------------------

def generate_summary(results, compiler_time, verilog_time, total_time):

    summary_file = OUTPUT / "output_summary.txt"

    successful = [r for r in results if r["valid"]]

    cycle_values = [
        r["cycles"] for r in successful
        if r["cycles"] is not None
    ]

    sim_values = [
        r["simulation_time"] for r in results
        if r["simulation_time"] is not None
    ]

    total_run_values = [r["total_time"] for r in results]

    with summary_file.open("w") as f:

        f.write("=" * 65 + "\n")
        f.write("             RISC-V CPU BENCHMARK SUMMARY\n")
        f.write("=" * 65 + "\n\n")

        f.write("Architecture       : Single-cycle\n")
        f.write(f"Total test cases   : {TOTAL_RUNS}\n")
        f.write(f"Successful runs    : {len(successful)}/{TOTAL_RUNS}\n")
        f.write(f"Failed runs        : {TOTAL_RUNS - len(successful)}\n\n")

        f.write("-" * 65 + "\n")
        f.write("INDIVIDUAL RESULTS\n")
        f.write("-" * 65 + "\n\n")

        for r in results:

            f.write(f"RUN {r['run']:02d}\n")
            f.write(f"  Cycles           : {r['cycles']}\n")
            f.write(f"  Simulation time  : ")

            if r["simulation_time"] is not None:
                f.write(f"{r['simulation_time']:.4f} seconds\n")
            else:
                f.write("N/A\n")

            if r["hardware_time_us"] is not None:
                f.write(f"  Estimated HW time: {r['hardware_time_us']:.4f} us\n")
            else:
                f.write("  Estimated HW time: N/A\n")

            f.write(f"  Total run time   : {r['total_time']:.4f} seconds\n")
            f.write(f"  Validation       : {'PASSED' if r['valid'] else 'FAILED'}\n")

            if r["error"]:
                f.write(f"  Details          : {r['error']}\n")

            if r["grid"]:
                f.write("  Solved grid      :\n")

                for row in range(4):
                    values = r["grid"][row * 4:row * 4 + 4]
                    f.write(f"    {values}\n")

            f.write("\n")

        f.write("-" * 65 + "\n")
        f.write("AGGREGATE RESULTS\n")
        f.write("-" * 65 + "\n\n")

        if cycle_values:

            f.write(f"Total cycles       : {sum(cycle_values)}\n")
            f.write(f"Average cycles     : {sum(cycle_values) / len(cycle_values):.2f}\n")
            f.write(f"Minimum cycles     : {min(cycle_values)}\n")
            f.write(f"Maximum cycles     : {max(cycle_values)}\n")

        else:
            f.write("Cycle statistics   : No successful runs\n")

        if sim_values:
            f.write(f"\nTotal simulation time : {sum(sim_values):.4f} seconds\n")
            f.write(f"Average simulation time: {sum(sim_values) / len(sim_values):.4f} seconds\n")

        hardware_values = [r["hardware_time_us"] for r in successful if r["hardware_time_us"] is not None]
        f.write(f"\nAssumed clock frequency: {TARGET_CLOCK_MHZ:.2f} MHz\n")
        if hardware_values:
            f.write(f"Average estimated HW time: {sum(hardware_values) / len(hardware_values):.4f} us\n")

        f.write("\n")
        f.write(f"C compilation time : {compiler_time:.4f} seconds\n")
        f.write(f"Verilog compile time: {verilog_time:.4f} seconds\n")
        f.write(f"Total benchmark time: {total_time:.4f} seconds\n")

        f.write("\n")
        f.write("=" * 65 + "\n")
        f.write("FINAL STATUS: ")
        f.write("ALL TESTS PASSED\n" if len(successful) == TOTAL_RUNS else "SOME TESTS FAILED\n")
        f.write("=" * 65 + "\n")

    print(f"\n[SUMMARY] Report saved to: {summary_file}")


# --------------------------------------------------
# MAIN
# --------------------------------------------------

def main():

    OUTPUT.mkdir(exist_ok=True)

    print("=" * 55)
    print("              RISC-V CPU BENCHMARK")
    print("=" * 55)

    benchmark_start = time.perf_counter()

    # Compile C software only once
    print("\n[1/4] Compiling Sudoku software...")

    compiler_time = compile_program()

    # Compile Verilog only once
    print("\n[2/4] Compiling Verilog CPU...")

    executable, verilog_time = compile_verilog()

    # Run five different puzzles
    print("\n[3/4] Running benchmarks...")

    results = []

    for run_number in range(1, TOTAL_RUNS + 1):

        result = benchmark_run(run_number, executable)

        results.append(result)

    total_time = time.perf_counter() - benchmark_start

    # Generate final report
    print("\n[4/4] Generating summary...")

    generate_summary(
        results,
        compiler_time,
        verilog_time,
        total_time
    )

    successful = sum(1 for r in results if r["valid"])

    print("\n" + "=" * 55)
    print("              FINAL BENCHMARK REPORT")
    print("=" * 55)

    print(f"Total runs          : {TOTAL_RUNS}")
    print(f"Successful runs     : {successful}")
    print(f"Failed runs         : {TOTAL_RUNS - successful}")

    print(f"Total benchmark time: {total_time:.4f} seconds")

    print("=" * 55)

    if successful != TOTAL_RUNS:
        sys.exit(1)


if __name__ == "__main__":
    main()
