# Acabamento das fotos do icon.py: contorno grosso, cor viva, 512x512. python icon_finish.py <pasta das fotos> <destino>
import glob, os, sys
from PIL import Image, ImageEnhance, ImageFilter

src, dst = sys.argv[1:3]


def square(im, n=512, m=6):
    im = im.crop(im.getbbox())
    k = (n - 2 * m) / max(im.size)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (n, n))
    out.alpha_composite(im, ((n - im.width) // 2, (n - im.height) // 2))
    return out


def outlined(im, px=17):
    im = im.crop(im.getbbox())
    big = Image.new("RGBA", (im.width + 4 * px, im.height + 4 * px))
    big.alpha_composite(im, (2 * px, 2 * px))
    alpha = big.getchannel("A")
    color = ImageEnhance.Color(big.convert("RGB")).enhance(1.25)
    color.putalpha(alpha)
    edge = alpha.filter(ImageFilter.GaussianBlur(px / 2)).point(lambda v: min(255, max(0, (v - 8) * 12)))
    out = Image.new("RGBA", big.size, (8, 14, 36, 0))
    out.putalpha(edge)
    out.alpha_composite(color)
    return out


for path in glob.glob(os.path.join(src, "*.png")):
    im = Image.open(path).convert("RGBA")
    x0, y0, x1, y1 = im.getbbox()
    assert x0 > 0 and y0 > 0 and x1 < im.width and y1 < im.height, path  # caixa cortada na foto
    im, name = outlined(im), os.path.basename(path)
    square(im).save(os.path.join(dst, name))
    if name == "Airport.png":  # prêmio "2x"
        two = Image.new("RGBA", (int(im.width * 1.6), int(im.height * 1.3)))
        back = im.resize((int(im.width * 0.9), int(im.height * 0.9)), Image.LANCZOS)
        two.alpha_composite(back, (two.width - back.width, 0))
        two.alpha_composite(im, (0, two.height - im.height))
        square(two).save(os.path.join(dst, "Airport2.png"))
