"""Side-by-side proof: smooth vs 55% studs at 256, 64 and 32 px (real pixels + 4x zoom)."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

def load(folder, name, s):
    return Image.open(Path(folder) / f"{name}_{s}.png").convert("RGBA")

def sheet(folder, a, b, out):
    W, H = 1120, 640
    im = Image.new("RGBA", (W, H), (28, 36, 60, 255))
    light = Image.new("RGBA", (W // 2, H), (240, 240, 245, 255))
    im.paste(light, (W // 2, 0))
    d = ImageDraw.Draw(im)
    for col, bg in ((0, "dark"), (1, "light")):
        x0 = col * W // 2
        for row, (name, label) in enumerate(((a, "smooth"), (b, "studs 55%"))):
            y0 = 30 + row * 300
            d.text((x0 + 12, y0 - 18), f"{label} on {bg}", fill=(255, 255, 255, 255) if col == 0 else (20, 20, 40, 255))
            im.alpha_composite(load(folder, name, 256), (x0 + 12, y0))
            im.alpha_composite(load(folder, name, 64), (x0 + 290, y0))
            im.alpha_composite(load(folder, name, 32), (x0 + 290, y0 + 90))
            z64 = load(folder, name, 64).resize((128, 128), Image.NEAREST)
            im.alpha_composite(z64, (x0 + 380, y0))
            z32 = load(folder, name, 32).resize((128, 128), Image.NEAREST)
            im.alpha_composite(z32, (x0 + 380, y0 + 140))
    im.convert("RGB").save(out)

if __name__ == "__main__":
    sheet(sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4])
