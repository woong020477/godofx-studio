#!/usr/bin/env python3
"""Local GodoFX driver. Python 3.9+ standard library."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]

def run(args, marker=None):
    result = subprocess.run([godot, "--path", str(ROOT), *args], cwd=ROOT,
                            capture_output=True, text=True, timeout=600)
    log = result.stdout + result.stderr
    if result.returncode or "ERROR:" in log or (marker and marker not in log):
        sys.exit(log[-5000:] or "Godot exited without a completion marker")
    print(marker or "Import complete", flush=True)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["check", "render", "extract"])
    parser.add_argument("source", nargs="?", type=Path)
    parser.add_argument("--start", type=int, default=0)
    parser.add_argument("--end", type=int, default=23)
    parser.add_argument("--light", type=int, default=145)
    parser.add_argument("--out", type=Path, default=ROOT/"output")
    opt = parser.parse_args()
    godot = os.environ.get("GODOT") or shutil.which("godot") or shutil.which("godot4")
    if not godot:
        parser.error("Install Godot 4.7.2 or set GODOT to its executable")
    if opt.mode != "check" and (not opt.source or not opt.source.is_file()):
        parser.error("Specify a readable input file")
    if opt.mode == "extract" and (not 0 <= opt.start <= opt.end or not 25 <= opt.light <= 250):
        parser.error("Supply an inclusive frame range and Light from 25 to 250")
    run(["--headless", "--import"])
    run(["--headless", "--script", "res://tracking_check.gd", "--quit-after", "5"], "PASS: area swap")
    if opt.mode != "check":
        opt.out.mkdir(parents=True, exist_ok=True)
        dest = Path(tempfile.mkdtemp(prefix=opt.mode+"-", dir=opt.out.resolve()))
        job = dict(mode=opt.mode, source=str(opt.source.resolve()), start=opt.start,
                   end=opt.end, light=opt.light, dest=str(dest))
        spec = dest/"job.json"
        spec.write_text(json.dumps(job, ensure_ascii=False), encoding="utf-8")
        print(dest, flush=True)
        run(["--resolution","1440x900","--","--godofx-job",str(spec)], "GODOFX VERIFIED")
        print((dest/"report.json").read_text(encoding="utf-8"))
