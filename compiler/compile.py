
import subprocess
import struct
import sys
from pathlib import Path

BASE = Path(__file__).resolve().parent.parent

GCC = "riscv-none-elf-gcc"
OBJCOPY = "riscv-none-elf-objcopy"
OBJDUMP = "riscv-none-elf-objdump"

source = Path(sys.argv[1]).resolve()
output = Path(sys.argv[2]).resolve()

output.mkdir(parents=True, exist_ok=True)

elf = output / "program.elf"
binary = output / "program.bin"
hex_file = output / "program.hex"
dis_file = output / "program.dis"

print("\n[COMPILER] Compiling RISC-V program...")

subprocess.run([
    GCC,
    "-std=gnu11",
    "-march=rv32i",
    "-mabi=ilp32",
    "-O2",
    "-ffreestanding",
    "-fno-builtin",
    "-fno-pic",
    "-fno-stack-protector",
    "-fno-asynchronous-unwind-tables",
    "-fno-unwind-tables",
    "-msmall-data-limit=0",
    "-nostdlib",
    "-Wl,-Ttext=0",
    "-Wl,-e,main",
    "-Wl,--build-id=none",
    "-Wl,--no-relax",
    str(source),
    "-o", str(elf)
], check=True)

print("[COMPILER] Converting ELF to binary...")

subprocess.run([
    OBJCOPY,
    "-O", "binary",
    str(elf),
    str(binary)
], check=True)

data = binary.read_bytes()

# Pad to 4-byte alignment
while len(data) % 4:
    data += b"\x00"

words = [
    struct.unpack_from("<I", data, i)[0]
    for i in range(0, len(data), 4)
]

with hex_file.open("w") as f:
    for word in words:
        f.write(f"{word:08x}\n")

with dis_file.open("w") as f:
    subprocess.run([
        OBJDUMP,
        "-d",
        str(elf)
    ], stdout=f, check=True)

print(f"[COMPILER] Generated {len(words)} instruction words")
print("[COMPILER] program.hex and program.dis ready")
