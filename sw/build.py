"""Build a board-specific MNIST ELF and byte-addressed ITCM simulation image."""
import argparse
import os
import shutil
import subprocess
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("board", choices=["ATK", "MLK"])
    parser.add_argument("--toolchain", type=Path, help="Nuclei GCC bin directory")
    args = parser.parse_args()
    binary_dir = args.toolchain
    if binary_dir is None:
        gcc_path = shutil.which("riscv-nuclei-elf-gcc")
        if gcc_path is None:
            parser.error("Set --toolchain to the Nuclei GCC bin directory.")
        binary_dir = Path(gcc_path).parent

    def tool(name):
        path = binary_dir / ("riscv-nuclei-elf-" + name + (".exe" if os.name == "nt" else ""))
        return str(path.resolve(strict=True))

    sw = Path(__file__).resolve().parent
    project = sw / "NICE_Systolic_MNIST_woCopy"
    build = sw / "build" / args.board
    build.mkdir(parents=True, exist_ok=True)
    soc = Path("hbird_sdk/SoC/hbirdv2")
    common = soc / "Common"
    board = soc / "Board/ddr200t"
    flags = ["-march=rv32imac", "-mabi=ilp32", "-mcmodel=medany", "-mno-save-restore",
             "-O2", "-ffunction-sections", "-fdata-sections", "-fno-common", "-g",
             "--specs=nano.specs", "--specs=nosys.specs"]
    defines = ["-D__IDE_RV_CORE=e203", "-DSOC_HBIRDV2", "-DBOARD_DDR200T",
               "-DDOWNLOAD_MODE=DOWNLOAD_MODE_ILM", '-DDOWNLOAD_MODE_STRING="ILM"',
               "-DARRAY_SIZE=" + ("16" if args.board == "ATK" else "32")]
    includes = ["-I" + str(p) for p in [Path("hbird_sdk/NMSIS/Core/Include"),
                common / "Include", board / "Include", Path("application")]]
    objects = []
    for folder, pattern in [(Path("application"), "*.c"), (common / "Source", "*.c"),
                            (common / "Source/Drivers", "*.c"), (common / "Source/Stubs", "*.c"),
                            (common / "Source/GCC", "*.S")]:
        for src in sorted((project / folder).glob(pattern)):
            relative = src.relative_to(project)
            obj = (build / "obj" / relative).with_suffix(".o")
            obj.parent.mkdir(parents=True, exist_ok=True)
            dialect = ["-std=gnu11"] if src.suffix == ".c" else ["-x", "assembler-with-cpp"]
            subprocess.run([tool("gcc"), *flags, *defines, *includes, *dialect,
                            "-c", str(relative), "-o", str(obj)], cwd=project, check=True)
            objects.append(str(obj))
    elf = build / "firmware.elf"
    script = board / "Source/GCC/gcc_hbirdv2_ilm.ld"
    stubs = ["_isatty", "_write", "_sbrk", "_read", "_close", "_fstat", "_lseek"]
    force = [item for symbol in stubs for item in ["-u", symbol]]
    subprocess.run([tool("g++"), *flags, "-T", str(script), "-nostartfiles", "-Wl,--gc-sections",
                    "-Wl,-Map," + str(build / "firmware.map"), *force, "-o", str(elf), *objects],
                   cwd=project, check=True)
    # Binary starts at the first load address (ILM). Initialized DTCM data has an ILM LMA.
    binary = build / "firmware.bin"
    subprocess.run([tool("objcopy"), "-O", "binary", str(elf), str(binary)], check=True)
    data = binary.read_bytes()
    if not 0 < len(data) <= 256 * 1024:
        raise ValueError("Load image exceeds the 256 KiB ITCM or is empty.")
    with (build / "firmware.mem").open("w", encoding="ascii") as stream:
        stream.write("@00000000\n")
        for i in range(0, len(data), 16):
            stream.write(" ".join(f"{byte:02x}" for byte in data[i:i+16]) + "\n")
    subprocess.run([tool("size"), str(elf)], check=True)


if __name__ == "__main__":
    main()
