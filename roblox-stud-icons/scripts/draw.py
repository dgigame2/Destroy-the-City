#!/usr/bin/env python3
"""Render selected vector drawings. Only load Python collections you trust."""

import argparse
import csv
import io
import json
import re
import runpy
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from xml.etree import ElementTree as ET

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from collection import ICONS
from ink import DEFAULT_RELIEF, RAMPS, Art

STYLES = {
    "stud": (True, True),
    "bare": (False, True),
    "smooth": (True, False),
    "plain": (False, False),
}


def render(svg, side):
    from PIL import Image

    size = str(max(side, 768))
    data = subprocess.check_output(
        ["rsvg-convert", "-w", size, "-h", size], input=svg.encode()
    )
    im = Image.open(io.BytesIO(data)).convert("RGBA")
    alpha = im.getchannel("A")
    b = alpha.getbbox()
    if not b or min(b[0], b[1], im.width - b[2], im.height - b[3]) < 3:
        raise ValueError(f"Blank or too close to edge at {size}px: {b}")
    return im


def rasterize(job):
    """One master per finish. Resize each file and each proof sample exactly once."""
    from PIL import Image

    name, style, svg, root, sizes, master = job
    try:
        im = render(svg, master)
    except ValueError as err:
        raise ValueError(f"{name}/{style}: {err}") from err
    samples = {}
    for size in sorted({32, 64, 128, *sizes}):
        tile = im.resize((size, size), Image.Resampling.LANCZOS)
        if size in sizes:
            folder = root / str(size)
            folder.mkdir(exist_ok=True)
            tile.save(folder / (name + ".png"))
        if size in (32, 64, 128):
            samples[size] = tile
    return name, style, samples


def proof(images, folder, styles):
    from PIL import Image, ImageDraw

    cols = min(6 - 6 % len(styles), len(images))
    rows = (len(images) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * 184, rows * 212), "#252942")
    pen = ImageDraw.Draw(sheet)
    for i, (name, style, samples) in enumerate(images):
        x, y = i % cols * 184, i // cols * 212
        for side, left, top, bg in [
            (128, 28, 4, "#777ca0"),
            (64, 9, 140, "#e8f2ff"),
            (32, 82, 156, "#252942"),
        ]:
            pen.rectangle(
                (x + left - 3, y + top - 3, x + left + side + 2, y + top + side + 2),
                fill=bg,
            )
            tile = samples[side]
            sheet.paste(tile, (x + left, y + top), tile)
        pen.text(
            (x + 119, y + 146),
            "Studs" if STYLES[style][1] else "No studs",
            fill="#cef66c",
        )
        if not STYLES[style][0]:
            pen.text((x + 119, y + 159), "No outline", fill="#dddfff")
        pen.multiline_text((x + 119, y + 174), name.replace("-", "\n"), fill="white")
    sheet.save(folder / "proof.png")


def gallery(folder, names, icons, styles, relief=DEFAULT_RELIEF):
    template = Path(__file__).with_name("gallery.html").read_text(encoding="utf8")
    data = []
    for name in names:
        art = {
            style: (folder / style / "svg" / (name + ".svg")).read_text(encoding="utf8")
            for style in styles
        }
        data.append({"name": name, "group": icons[name][0], "art": art})
    payload = json.dumps(data, separators=(",", ":")).replace("<", r"\u003c")
    (folder / "gallery.html").write_text(
        template.replace('max="160" value="55"', f'max="160" value="{relief}"').replace(
            "/*DATA*/[]", payload
        ),
        encoding="utf8",
    )


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument(
        "names", nargs="*", help="Icon slugs. Default is the whole collection."
    )
    p.add_argument("--list", action="store_true")
    p.add_argument(
        "--collection", type=Path, help="Trusted Python file exporting ICONS"
    )
    p.add_argument("--out", type=Path, default=Path("tiles"))
    p.add_argument(
        "--styles",
        default=None,
        help="Comma list of stud,bare,smooth,plain or all (default: stud,smooth)",
    )
    p.add_argument(
        "--check-preview",
        type=Path,
        metavar="FOLDER",
        help="Require --full to reproduce every reviewed SVG and thumbnail in a preview.",
    )
    mode = p.add_mutually_exclusive_group()
    mode.add_argument(
        "--preview",
        action="store_true",
        help="Proof at 32,64,256 from a 1024 master. Defaults to stud only.",
    )
    mode.add_argument(
        "--full",
        action="store_true",
        help="All finishes at 32,64,256,512,1024 plus SVG, proof and gallery.",
    )
    mode.add_argument(
        "--png", default="", help="Comma list of pixel sizes, e.g. 64,256,512"
    )
    p.add_argument(
        "--swap", action="append", default=[], help="Colour ramp pair, e.g. rose=mint"
    )
    p.add_argument(
        "--pitch",
        type=int,
        default=None,
        help="One square grid across the whole icon (default 38)",
        choices=range(20, 61),
        metavar="20..60",
    )
    p.add_argument(
        "--relief",
        type=int,
        default=None,
        choices=range(161),
        metavar="0..160",
        help=f"Percent strength of stud lighting. Default {DEFAULT_RELIEF}.",
    )
    args = p.parse_args()
    if args.check_preview and not args.full:
        p.error("--check-preview requires --full")
    collection = (
        runpy.run_path(str(args.collection)) if args.collection else {"ICONS": ICONS}
    )
    icons = collection["ICONS"]
    # Store art direction with a collection. Explicit overrides always win.
    for key, default, limits in (
        ("pitch", 38, range(20, 61)),
        ("relief", DEFAULT_RELIEF, range(161)),
    ):
        if getattr(args, key) is None:
            value = collection.get(key.upper(), default)
            if type(value) is not int or value not in limits:
                p.error(
                    f"{key.upper()} must be an integer in {limits.start}..{limits.stop - 1}"
                )
            setattr(args, key, value)
    if args.preview:
        args.png = "32,64,256"
        if args.styles is None:
            args.styles = "stud"
    if args.full:
        args.png = "32,64,256,512,1024"
        if args.styles is None:
            args.styles = "all"
    if args.styles is None:
        args.styles = "stud,smooth"
    if args.list:
        for n, (group, _, _) in icons.items():
            print(group, n, sep="\t")
        return
    names = args.names or list(icons)
    styles = list(STYLES) if args.styles == "all" else args.styles.split(",")
    if (
        not names
        or len(set(names)) != len(names)
        or any(n not in icons or not re.fullmatch("[a-z0-9-]+", n) for n in names)
    ):
        p.error("Use unique slugs from --list")
    if not set(styles) <= STYLES.keys() or len(set(styles)) != len(styles):
        p.error("Use unique styles from " + ", ".join(STYLES))
    remap = {}
    for spec in args.swap:
        k, _, v = spec.partition("=")
        if k not in RAMPS or v not in RAMPS:
            p.error("Ramps: " + ", ".join(RAMPS))
        remap[k] = v
    sizes = []
    if args.png:
        try:
            sizes = sorted(set(map(int, args.png.split(","))))
        except ValueError:
            p.error("PNG sizes must be integers")
        if min(sizes) < 16 or max(sizes) > 4096:
            p.error("PNG size range is 16..4096")
        if not shutil.which("rsvg-convert"):
            p.error("Install librsvg for PNG or omit --png for SVG only")
        try:
            from PIL import Image

            _ = Image.Resampling.LANCZOS
        except (ImportError, AttributeError):
            p.error("Install Pillow 10+ for PNG or omit --png")
    reviewed = set()
    if args.check_preview:
        manifest = args.check_preview / "manifest.csv"
        if not manifest.is_file():
            p.error("Missing preview manifest")
        with manifest.open(encoding="utf8", newline="") as f:
            reviewed = {row["path"] for row in csv.DictReader(f)}
        eligible = {
            f"{style}/{size}/{name}.{ext}"
            for name in names
            for style in styles
            for size, ext in (("svg", "svg"), (32, "png"), (64, "png"), (256, "png"))
        }
        if not reviewed or not reviewed <= eligible:
            p.error(
                "This preview does not match the subjects and finishes being exported"
            )
    if args.out.exists() and (not args.out.is_dir() or any(args.out.iterdir())):
        p.error("Choose a fresh output directory to keep earlier work")
    args.out.mkdir(parents=True, exist_ok=True)
    rows = []
    jobs = []
    master = 1024 if args.preview else max(sizes, default=0)
    for name in names:
        group, angle, fn = icons[name]
        drawing = Art(args.pitch, remap)
        fn(drawing)
        if not drawing.body or not drawing.edge:
            raise ValueError(f"{name}: missing art or silhouette")
        for style in styles:
            svg = drawing.svg(name, *STYLES[style], angle, args.relief)
            ET.fromstring(svg)
            root = args.out / style
            (root / "svg").mkdir(exist_ok=True, parents=True)
            (root / "svg" / (name + ".svg")).write_text(svg, encoding="utf8")
            rows.append((name, group, style, "svg", f"{style}/svg/{name}.svg"))
            if sizes:
                jobs.append((name, style, svg, root, sizes, master))
                rows.extend(
                    (name, group, style, size, f"{style}/{size}/{name}.png")
                    for size in sizes
                )
    # Independent renders share no output paths. Limit live RGBA buffers at large sizes.
    workers = min(4, len(jobs), max(1, 4 * 1024**2 // max(1, master) ** 2))
    if workers > 1:
        with ThreadPoolExecutor(max_workers=workers) as pool:
            images = list(pool.map(rasterize, jobs))
    else:
        images = list(map(rasterize, jobs))
    if images:
        proof(images, args.out, styles)
    for path in sorted(reviewed):
        source = args.check_preview / path
        if (
            not source.is_file()
            or source.read_bytes() != (args.out / path).read_bytes()
        ):
            p.error(f"Preview mismatch at {path}. Review the changes before delivery.")
    if reviewed:
        print(f"Matched {len(reviewed)} reviewed files")
    with (args.out / "manifest.csv").open("w", encoding="utf8", newline="") as f:
        csv.writer(f).writerows([("name", "group", "style", "size", "path"), *rows])
    if args.preview:
        print(f"Preview of {len(names)} drawings in {args.out}")
        return
    gallery(args.out, names, icons, styles, args.relief)
    print(f"{len(names)} drawings, {len(rows)} assets in {args.out}")


if __name__ == "__main__":
    main()
