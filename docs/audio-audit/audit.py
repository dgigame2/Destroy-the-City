"""Auditoria de som. Entrada: capturas do AudioAnalyzer no Studio (capture.txt).
Uso: python audit.py            -> metrics + spectrograms.png
Formato de cada linha: #nome|assetId|duracao|janela|ms,rms,peak,48 bandas;...
Banda: 40 Hz..16 kHz em escala log; 1 caractere = dB em passos de 1,5 a partir de -96.
"""
import math, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = pathlib.Path(__file__).parent
A = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"


def load():
    out = {}
    for line in (HERE / "capture.txt").read_text(encoding="utf-8").splitlines():
        if not line.startswith("#"):
            continue
        name, _asset, dur, _win, body = line[1:].split("|")
        rows = [r.split(",") for r in body.split(";")]
        n = len(rows[0][3])
        t = np.array([int(r[0]) for r in rows]) / 1000
        rms = np.array([float(r[1]) for r in rows])
        peak = np.array([float(r[2]) for r in rows])
        db = np.array([[A.index(c) * 1.5 - 96 for c in r[3]] for r in rows])
        freq = 40 * 400 ** ((np.arange(n) + 0.5) / n)
        out[name] = dict(dur=float(dur), t=t, rms=rms, peak=peak, db=db, freq=freq)
    return out


def a_weight(f):
    f2 = f**2
    r = (12194**2 * f2**2) / (
        (f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2)
    )
    return (r * 10 ** (2.0 / 20)) ** 2  # ganho em potencia


def metrics(d, pitch=1.0):
    """pitch = PlaybackSpeed: desloca o espectro (ponderacao A recalculada)."""
    p = 10 ** (d["db"] / 10)
    p[d["db"] <= -95] = 0
    f = d["freq"] * pitch
    total = p.sum(1)
    ratio = np.divide((p * a_weight(f)).sum(1), total, out=np.zeros_like(total), where=total > 0)
    power = d["rms"] ** 2 * ratio
    t = d["t"] / pitch
    win = [power[(t >= s) & (t < s + 0.3)].mean() for s in t if ((t >= s) & (t < s + 0.3)).any()]
    loud = 10 * math.log10(max(max(win), 1e-12))
    spec = p.sum(0)
    spec = spec / spec.sum()
    return dict(
        loud=loud,
        peak=20 * math.log10(max(d["peak"].max(), 1e-6)),
        centroid=float((spec * f).sum()),
        low=float(spec[f < 120].sum()),
        harsh=float(spec[(f >= 2500) & (f < 6500)].sum()),
    )


def sheet(data, path):
    names = sorted(data)
    w, h, pad, cols = 360, 150, 26, 4
    img = Image.new("RGB", (cols * w, math.ceil(len(names) / cols) * (h + pad)), (18, 18, 22))
    draw = ImageDraw.Draw(img)
    font = ImageFont.load_default()
    stops = np.array([[0, 0, 4], [60, 9, 101], [160, 40, 99], [237, 105, 37], [252, 255, 164]])
    for i, name in enumerate(names):
        d = data[name]
        m = metrics(d)
        v = np.clip((d["db"] + 90) / 80, 0, 1)
        grid = np.linspace(d["t"][0], d["t"][-1], w - 40)
        idx = np.clip(np.searchsorted(d["t"], grid), 0, len(d["t"]) - 1)
        col = v[idx].T[::-1]
        rgb = np.stack([np.interp(col, np.linspace(0, 1, 5), stops[:, c]) for c in range(3)], -1)
        tile = Image.fromarray(rgb.astype(np.uint8)).resize((w - 40, h), Image.NEAREST)
        x, y = (i % cols) * w, (i // cols) * (h + pad)
        img.paste(tile, (x + 34, y + pad - 4))
        draw.text(
            (x + 4, y + 6),
            f"{name}  {d['dur']:.2f}s  {m['loud']:.0f} dB(A)  pico {m['peak']:.0f}  centro {m['centroid']:.0f} Hz",
            fill=(235, 235, 235),
            font=font,
        )
        for hz, label in ((100, "100"), (1000, "1k"), (8000, "8k")):
            yy = y + pad - 4 + h - int(math.log(hz / 40) / math.log(400) * h)
            draw.text((x + 8, yy - 6), label, fill=(150, 150, 160), font=font)
    img.save(path)


if __name__ == "__main__":
    data = load()
    sheet(data, HERE / "spectrograms.png")
    print(f"{'asset':16}{'dur':>6}{'dB(A)':>7}{'pico':>6}{'centro':>8}{'<120':>6}{'2.5-6k':>7}")
    for name, d in sorted(data.items()):
        m = metrics(d)
        print(
            f"{name:16}{d['dur']:6.2f}{m['loud']:7.1f}{m['peak']:6.1f}{m['centroid']:8.0f}"
            f"{m['low']*100:5.0f}%{m['harsh']*100:6.0f}%"
        )
