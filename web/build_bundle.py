#!/usr/bin/env python3
"""Build the original DOS program and produce a small deterministic js-dos bundle."""
from pathlib import Path
import argparse
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("--nasm", default="nasm")
parser.add_argument("--output", type=Path, default=ROOT/"web/pong.jsdos")
parser.add_argument("--self-test", action="store_true")
args = parser.parse_args()
build = ROOT/"build"
build.mkdir(exist_ok=True)
program = "SELFTEST.COM" if args.self_test else "PONG.COM"
binary = build / program.lower()
cmd = [args.nasm, "-f", "bin", "-w+all", "-Werror", "-w-reloc-abs-word"]
if args.self_test:
    cmd += ["-DSELF_TEST=1"]
subprocess.run(cmd + ["-o", str(binary), "src/pong.asm"], cwd=ROOT, check=True)

config = f"""[sdl]
autolock=false
[dosbox]
machine=vgaonly
memsize=16
[cpu]
core=normal
cycles=fixed 3000
[render]
frameskip=0
scaler=none
[mixer]
nosound=true
[speaker]
pcspeaker=false
[autoexec]
@echo off
mount c .
c:
{program}
"""
# Return to DOS when the guest exits. The wrapper detects it and releases the
# emulator, while the guest self-test reads RESULT.TXT from the virtual disk.
args.output.parent.mkdir(parents=True, exist_ok=True)
with zipfile.ZipFile(args.output, "w") as archive:
    for name, data in ((".jsdos/dosbox.conf",config.encode("ascii")),
                       (program,binary.read_bytes())):
        info = zipfile.ZipInfo(name, date_time=(1980,1,1,0,0,0))
        info.compress_type = zipfile.ZIP_DEFLATED
        info.external_attr = 0o644 << 16
        archive.writestr(info, data)
print(f"{args.output}: {binary.stat().st_size} byte original x86 binary")
