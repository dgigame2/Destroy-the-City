import glob, os, sys
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw
OUT = sys.argv[1]
for f in sorted(glob.glob("*_raw.png")):
    im = Image.open(f).convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    rgb = ImageEnhance.Color(im.convert("RGB")).enhance(1.35); a = im.getchannel("A"); im = rgb.convert("RGBA"); im.putalpha(a)
    side = max(im.size); c = int(side * 1.18)
    base = Image.new("RGBA", (c, c), (0, 0, 0, 0)); base.alpha_composite(im, ((c - im.width) // 2, (c - im.height) // 2))
    r = int(side * 0.032)
    grow = base.getchannel("A").point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.GaussianBlur(r * 0.6)).point(lambda v: 255 if v > 4 else 0).filter(ImageFilter.GaussianBlur(1.2))
    out = Image.new("RGBA", base.size, (5, 3, 30, 0)); out.putalpha(grow); out.alpha_composite(base)
    out.resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, f[2:-8] + ".png"))
names = [os.path.basename(f)[2:-8] for f in sorted(glob.glob("*_raw.png"))]
sheet = Image.new("RGB", (1600, 800 + 130), (46, 150, 235)); d = ImageDraw.Draw(sheet)
for i, n in enumerate(names):
    t = Image.open(os.path.join(OUT, n + ".png")); big = t.resize((400, 400), Image.LANCZOS)
    sheet.paste(big, (i % 4 * 400, i // 4 * 400), big); d.text((i % 4 * 400 + 12, i // 4 * 400 + 8), f"{i+1} {n}", fill="white")
    s = t.resize((64, 64), Image.LANCZOS); sheet.paste(s, (80 + i * 190, 835), s)
sheet.save("sheet.png"); sheet.save(os.path.join(OUT, "_folha_preview.png")); print(len(names), names)
