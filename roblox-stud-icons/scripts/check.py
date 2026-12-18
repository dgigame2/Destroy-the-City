"""Smoke-test the fast path, the reviewed-file guard, the domed chest and the raised samples."""

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]


def draw(folder, *args, expected=None, collection="chest.py"):
    result = subprocess.run(
        [
            sys.executable,
            ROOT / "scripts/draw.py",
            "--collection",
            ROOT / "references" / collection,
            "--out",
            folder,
            *args,
        ],
        check=False,
        capture_output=True,
        text=True,
    )
    if expected is None:
        assert result.returncode == 0, result.stderr
    else:
        assert result.returncode != 0 and expected in result.stderr, result.stderr


def check(base):
    review, final = base / "review", base / "final"
    draw(review, "--preview", "--styles", "all")
    draw(final, "--full", "--check-preview", review)
    assert (review / "proof.png").read_bytes() == (final / "proof.png").read_bytes()
    assert len(list(final.glob("*/*/*.png"))) == 20
    assert 'max="160" value="55"' in (final / "gallery.html").read_text(encoding="utf8")
    for style in ("stud", "smooth", "bare", "plain"):
        svg = (final / style / "svg/chest.svg").read_text(encoding="utf8")
        texture = style in ("stud", "bare")
        # Four hand-projected surfaces and the raised lower edge of the lock.
        assert svg.count('data-studs="edge" clip-path="url(#fold-') == (
            4 if texture else 0
        )
        assert svg.count('data-studs="edge" clip-path="url(#return-') == int(texture)
        assert svg.count("<pattern ") == int(texture)
        if texture:
            assert 'data-base=".22" stop-opacity="0.121"' in svg
        master = Image.open(final / style / "1024/chest.png")
        for size in (32, 64, 256):
            tile = Image.open(review / style / str(size) / "chest.png")
            assert (
                tile.tobytes()
                == master.resize((size, size), Image.Resampling.LANCZOS).tobytes()
            )
    raised = base / "raised"
    draw(raised, "--preview", "--styles", "all", collection="raised.py")
    assert len(list(raised.glob("*/svg/*.svg"))) == 20
    for name in ("camera", "mushroom", "treasure-map", "axolotl", "hourglass"):
        for textured, smooth in (("bare", "plain"), ("stud", "smooth")):
            a, b = (
                Image.open(raised / style / "256" / (name + ".png"))
                for style in (textured, smooth)
            )
            # Allow subpixel rounding where the pattern meets a transparent edge.
            assert (
                ImageChops.difference(
                    a.getchannel("A"), b.getchannel("A")
                ).getextrema()[1]
                < 25
            ), name
            assert a.convert("RGB").tobytes() != b.convert("RGB").tobytes(), name
    # The curved wall below the hourglass rim needs its own row. The center
    # cap lights up, its lower contact darkens, and the gap stays untouched.
    for style in ("stud", "bare", "smooth", "plain"):
        svg = (raised / style / "svg/hourglass.svg").read_text(encoding="utf8")
        textured = style in ("stud", "bare")
        assert svg.count('data-studs="edge"') == (3 if textured else 0)
        assert svg.count("<pattern ") == int(textured)
    with (
        Image.open(raised / "bare/256/hourglass.png") as on,
        Image.open(raised / "plain/256/hourglass.png") as off,
    ):
        assert on.getpixel((128, 70))[2] > off.getpixel((128, 70))[2] + 20
        assert on.getpixel((128, 76))[0] < off.getpixel((128, 76))[0] - 8
        assert on.getpixel((147, 73)) == off.getpixel((147, 73))
    # Isolate a single tile. The central cap sits above a left and lower
    # shadow. A second cap one pitch to the right follows the face tilt.
    swatch = base / "swatch.py"
    swatch.write_text(
        'from ink import box\ndef pad(a): a.raised(box(48,48,160,160,20), "#f6385b", "#b90f34")\n'
        'ICONS = {"sample": ("Study", -6, pad)}\n',
        encoding="utf8",
    )
    draw(base / "tile", "--styles", "bare", "--png", "1024", collection=swatch)
    with Image.open(base / "tile/bare/1024/sample.png") as im:

        def green(x, y):
            return im.getpixel((x, y))[1]

        assert green(512, 512) > green(483, 515) + 14
        assert green(512, 512) > green(515, 542) + 14
        assert green(512, 469) > green(512, 555)
        assert green(663, 496) > green(663, 527) + 12
    draw(final, "--preview", expected="fresh output directory")
    draw(
        base / "changed",
        "--full",
        "--check-preview",
        review,
        "--relief",
        "0",
        expected="Preview mismatch",
    )
    assert not (base / "changed/gallery.html").exists()


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        check(Path(folder))
    print(
        "Thumbnail fidelity, projected panels, raised edges and mismatch checks passed."
    )
