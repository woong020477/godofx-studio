"""Render trusted project scenes with Godot and audit every captured frame."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def audit(rows, beats, fps):
    errors, warnings = [], []
    if max(r["delta"] for r in rows) < .05:
        errors.append("No visible animation")
    if max(r["luma"] for r in rows) < 1:
        errors.append("Near-black output")
    frozen = 0
    for r in rows:
        f = r["frame"]
        frozen = frozen + 1 if f and r["delta"] < .01 else 0
        if frozen == fps//2:
            warnings.append(f"F{f}: half-second hold")
        if r["white"] > .15:
            errors.append(f"F{f}: excessive white coverage")
        if r["edge"] > .025:
            warnings.append(f"F{f}: bright border, check cropping")
        if r["delta"] > 35:
            warnings.append(f"F{f}: abrupt change or flash")
    for f in beats:
        if max(r["delta"] for r in rows[max(0,f-2):f+3]) < .1:
            errors.append(f"F{f}: no visible change near expected beat")
    return dict(ok=not errors, errors=errors, warnings=warnings,
                peak_frame=max(rows,key=lambda r:r["luma"])["frame"],
                peak_change=max(rows,key=lambda r:r["delta"])["frame"])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("scene",type=Path)
    p.add_argument("--frames",type=int,default=150)
    p.add_argument("--fps",type=int,choices=[24,30,60],default=30)
    p.add_argument("--beats",type=int,nargs="*",default=[])
    p.add_argument("--hd",action="store_true")
    p.add_argument("--references",type=Path,help="JSON art brief with sources and review criteria")
    p.add_argument("--angle",type=float,default=0,help="Orbit the active 3D camera in degrees around its focus")
    p.add_argument("--focus",type=float,nargs=3,default=[0,0,0])
    a = p.parse_args()
    refs = []
    if a.references:
        from references import brief
        refs = brief(a.references)
    if not 2 <= a.frames <= 900 or any(f<0 or f>=a.frames for f in a.beats):
        p.error("Use 2..900 frames and zero-based beats within the clip")
    scene = a.scene.resolve()
    if ROOT not in scene.parents or not scene.is_file() or scene.suffix != ".tscn":
        p.error("Choose a trusted .tscn inside this project")
    godot = os.getenv("GODOT") or shutil.which("godot") or shutil.which("godot4")
    if not godot or not shutil.which("ffmpeg"):
        p.error("Install Godot and FFmpeg")
    (ROOT/"output").mkdir(exist_ok=True)
    dst = Path(tempfile.mkdtemp(prefix="visual-",dir=ROOT/"output"))
    (dst/".gdignore").touch()
    def engine(args):
        proc = subprocess.run([godot,"--path",str(ROOT),*args],capture_output=True,text=True,timeout=300)
        log = proc.stdout + proc.stderr
        with (dst/"godot.log").open("a",encoding="utf-8") as log_file:
            log_file.write(log)
        if proc.returncode or "ERROR:" in log or ("--script" in args and "CAPTURE COMPLETE" not in log):
            sys.exit(str(dst)+"\n"+log[:4000])
    engine(["--headless","--import"])
    engine(["--resolution","1920x1080" if a.hd else "960x540","--fixed-fps",str(a.fps),
            "--script","res://harness/capture.gd","--","res://"+scene.relative_to(ROOT).as_posix(),str(dst),str(a.frames),str(a.angle),*map(str,a.focus)])
    rows = json.loads((dst/"metrics.json").read_text())
    result = audit(rows,a.beats,a.fps)
    picks = sorted(set([round(i*(a.frames-1)/11) for i in range(12)] + a.beats + [result["peak_frame"],result["peak_change"]]))
    ff = ["ffmpeg","-loglevel","error","-framerate",str(a.fps),"-i",str(dst/"%04d.png")]
    subprocess.run(ff+["-an","-c:v","libx264","-crf","16","-pix_fmt","yuv420p","-movflags","+faststart",str(dst/"preview.mp4")],check=True)
    select = "+".join(f"eq(n\\,{i})" for i in picks)
    subprocess.run(ff+["-vf",f"select={select},scale=320:180,tile=4x{(len(picks)+3)//4}","-frames:v","1",str(dst/"sheet.png")],check=True)
    if refs:
        from references import board
        board(dst,refs,picks)
    result.update(references=refs,angle=a.angle,focus=a.focus,directory=str(dst),frames=len(rows),fps=a.fps,sheet_frames=picks,beats=a.beats)
    (dst/"report.json").write_text(json.dumps(result,indent=2))
    print(json.dumps(result))
    return 0 if result["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
