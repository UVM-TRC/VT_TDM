"""Point the Vermont Travel Model code at a new location.

Rewrites VTM_Macro_List.lst so every macro file is listed with its full path in the
code folder (the GISDK compiler needs full paths), and optionally changes the
default model folder that VTM_GUI.rsc shows the first time the dialog opens.

The model folder can also be chosen at run time with the Browse... button in the
model dialog box. That choice is remembered, so --model-dir is only needed to change
the default for a fresh installation.

Usage (run from anywhere):
    python set_model_paths.py
        Rewrite the .lst for the folder this script is in.
    python set_model_paths.py --code-dir "D:\\VTM\\Model Code"
        Rewrite the .lst for a different code folder.
    python set_model_paths.py --model-dir "D:\\VTM\\June 2026 Lamoille"
        Also set the GUI's default model folder.
    Add --dry-run to show the changes without writing anything.

After running it, recompile VTM_Macro_List.lst in TransCAD (Tools > GIS Developer's Kit).
"""

import argparse
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
LST_NAME = "VTM_Macro_List.lst"
GUI_NAME = "VTM_GUI.rsc"

# Compile order used when no existing .lst is found. VTM_GUI.rsc must be first.
DEFAULT_ORDER = [
    "VTM_GUI.rsc",
    "TripGen_Production.rsc",
    "TripGen_Attraction.rsc",
    "TripGen_External.rsc",
    "TripDist_Gravity.rsc",
    "TripDist_External.rsc",
    "Assignment.rsc",
    "Forecast.rsc",
    "Subarea.rsc",
    "Criticality3.rsc",
]

# Matches the return line inside Macro "VTM Default Model Dir" in VTM_GUI.rsc
DEFAULT_DIR_RE = re.compile(
    r'(Macro "VTM Default Model Dir"\s*\r?\n\s*Return\(")([^"]*)("\))'
)


def gisdk_string(path: Path) -> str:
    """Write a Windows path the way the GISDK files store it, with doubled backslashes."""
    return str(path).replace("\\", "\\\\")


def read_order(lst_path: Path) -> list[str]:
    """Keep the macro file names and order from the existing .lst, whatever folders it pointed at."""
    if not lst_path.exists():
        return list(DEFAULT_ORDER)
    names = []
    for line in lst_path.read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if line:
            names.append(re.split(r"[\\/]+", line)[-1])
    return names or list(DEFAULT_ORDER)


def build_lst(code_dir: Path, lst_path: Path) -> tuple[str, list[str]]:
    names = read_order(lst_path)
    problems = [f"missing: {code_dir / n}" for n in names if not (code_dir / n).exists()]
    listed = {n.lower() for n in names}
    for extra in sorted(code_dir.glob("*.rsc")):
        if extra.name.lower() not in listed:
            problems.append(f"not in the macro list (left out): {extra.name}")
    text = "\n".join(gisdk_string(code_dir / n) for n in names) + "\n"
    return text, problems


def set_default_dir(gui_text: str, model_dir: Path) -> str:
    if not DEFAULT_DIR_RE.search(gui_text):
        sys.exit(f'Could not find Macro "VTM Default Model Dir" in {GUI_NAME}.')
    return DEFAULT_DIR_RE.sub(lambda m: m.group(1) + gisdk_string(model_dir) + m.group(3), gui_text, count=1)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--code-dir", type=Path, default=HERE,
                    help="Folder containing the .rsc macro files (default: this script's folder)")
    ap.add_argument("--model-dir", type=Path,
                    help="Model folder with GIS Files, Input Files, Growth Forecasts and Output")
    ap.add_argument("--dry-run", action="store_true", help="Show the changes without writing files")
    args = ap.parse_args()

    code_dir = args.code_dir.resolve()
    if not code_dir.is_dir():
        sys.exit(f"Code folder does not exist: {code_dir}")
    lst_path = code_dir / LST_NAME
    gui_path = code_dir / GUI_NAME

    lst_text, problems = build_lst(code_dir, lst_path)
    print(f"{LST_NAME} ->\n{lst_text}")
    for p in problems:
        print(f"WARNING: {p}")

    gui_new = None
    if args.model_dir is not None:
        model_dir = args.model_dir.resolve()
        print(f"Default model folder in {GUI_NAME} -> {model_dir}")
        if not (model_dir / "GIS Files" / "The Vermont Travel Model.map").exists():
            print(f"WARNING: {model_dir} does not contain GIS Files\\The Vermont Travel Model.map")
        if not gui_path.exists():
            sys.exit(f"{gui_path} not found.")
        # newline="" keeps the file's existing line endings when it is written back
        with open(gui_path, encoding="utf-8", newline="") as f:
            gui_new = set_default_dir(f.read(), model_dir)

    if args.dry_run:
        print("\nDry run: nothing written.")
        return

    lst_path.write_text(lst_text, encoding="utf-8", newline="\r\n")
    print(f"Wrote {lst_path}")
    if gui_new is not None:
        gui_path.write_text(gui_new, encoding="utf-8", newline="")
        print(f"Wrote {gui_path}")
    print("Now recompile the macro list in TransCAD (Tools > GIS Developer's Kit).")


if __name__ == "__main__":
    main()
