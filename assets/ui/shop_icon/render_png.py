"""Rasterize SVGs to transparent PNGs with headless Edge (no rsvg needed).

Usage: py -3 render_png.py OUT_DIR NAME=path/to.svg [NAME=path.svg ...]
Renders each SVG at 1024 px on a transparent page, then downsamples with
Lanczos to 32, 64, 256 and 1024 px, like the skill's own exporter.
"""

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
SIZES = (32, 64, 256, 1024)


def render(svg: Path, out_dir: Path, name: str) -> None:
    big = (out_dir / f"{name}_1024.png").resolve()
    with tempfile.TemporaryDirectory() as tmp:
        html = Path(tmp) / "p.html"
        html.write_text(
            '<!doctype html><meta charset="utf-8"><style>html,body{margin:0;background:transparent}'
            'img{display:block;width:1024px;height:1024px}</style>'
            f'<img src="{svg.resolve().as_uri()}">',
            encoding="utf8",
        )
        subprocess.run(
            [EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars",
             "--default-background-color=00000000", "--window-size=1024,1024",
             f"--user-data-dir={tmp}/prof", f"--screenshot={big}", html.as_uri()],
            check=True, capture_output=True, timeout=120,
        )
    im = Image.open(big).convert("RGBA")
    for s in SIZES:
        if s != 1024:
            im.resize((s, s), Image.Resampling.LANCZOS).save(out_dir / f"{name}_{s}.png")
    im.save(big)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for spec in sys.argv[2:]:
        n, _, p = spec.partition("=")
        render(Path(p), out, n)
