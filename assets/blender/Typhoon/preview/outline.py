from PIL import Image, ImageFilter, ImageEnhance
im = Image.open("raw.png").convert("RGBA")
im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
rgb = ImageEnhance.Color(im.convert("RGB")).enhance(1.35); a = im.getchannel("A"); im = rgb.convert("RGBA"); im.putalpha(a)
side = max(im.size); canvas = int(side * 1.18)
base = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
base.alpha_composite(im, ((canvas - im.width) // 2, (canvas - im.height) // 2))
mask = base.getchannel("A").point(lambda v: 255 if v > 90 else 0)
r = int(side * 0.032)
grow = mask.filter(ImageFilter.GaussianBlur(r * 0.6)).point(lambda v: 255 if v > 4 else 0).filter(ImageFilter.GaussianBlur(1.2))
out = Image.new("RGBA", base.size, (5, 3, 30, 0)); out.putalpha(grow); out.alpha_composite(base)
out = out.resize((1024, 1024), Image.LANCZOS); out.save("icon.png")
sheet = Image.new("RGB", (1024 + 220, 1024), (80, 80, 80))
bg = Image.new("RGB", (1024, 1024), (46, 150, 235)); bg.paste(out, (0, 0), out); sheet.paste(bg, (0, 0))
y = 40
for s in (128, 64):
    t = out.resize((s, s), Image.LANCZOS); sheet.paste(t, (1024 + (220 - s) // 2, y), t); y += s + 50
sheet.save("preview.png")
