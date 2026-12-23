"""Mirror the public skill into agent discovery directories without symlinks."""
import argparse
from pathlib import Path

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true")
args = parser.parse_args()
source = (root / "SKILL.md").read_bytes()
for directory in (".agents", ".claude"):
    target = root / directory / "skills/godofx-studio/SKILL.md"
    if target.is_symlink() or target.parent.is_symlink():
        raise SystemExit(f"Expected regular files in {directory}")
    if args.check:
        if not target.is_file() or target.read_bytes() != source:
            raise SystemExit(f"Run python3 harness/sync_skills.py to update {target}")
    else:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(source)
