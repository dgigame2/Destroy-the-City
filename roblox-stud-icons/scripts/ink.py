"""Small, dependency-free vector drawing primitives. Units are 1/256 of a tile."""

import re
from math import cos, pi, radians, sin
from xml.sax.saxutils import escape

# Flat planes in light, local and shade. Use the undertone only at deep overlaps.
RAMPS = {
    "gold": "ffd41f ffc41d ffa727 ff7b22",
    "honey": "ffb41f ff941f ff7024 dc4820",
    "rose": "ff6180 f7375c d31e49 aa1345",
    "gum": "ff96cb ff66ab e93a8a b6266e",
    "grape": "c478fe ab4bfc 8c30e3 6f25ba",
    "blue": "4dc9ff 33a8ff 3386ff 2365cc",
    "ice": "89ebff 4dc9ff 33a8ff 3386ff",
    "mint": "3edbc2 11aea8 118785 0c716e",
    "leaf": "8fda49 58c23d 31a53e 008745",
    "pine": "39b742 009345 007231 00632d",
    "cream": "fff0b8 ffd48a f4ad62 e1803c",
    "snow": "ffffff e2f2ff adcfe9 759eba",
    "steel": "6bb5d6 4aa6c6 307d91 266e7f",
    "night": "665a95 494681 343365 292653",
    "wood": "eb9145 ca6332 aa4826 833123",
    "cocoa": "b85c36 993d2d 7b2a2c 55202d",
}
INK = "#040435"
DEFAULT_RELIEF = 55
# Grow the rounded tile about its center. Leave pitch and pixel steps alone.
STUD_SCALE = 1.08


def oval(x, y, r, h=None):
    h = r if h is None else h
    return f"M{x - r} {y}a{r} {h} 0 1 0 {2 * r} 0a{r} {h} 0 1 0 {-2 * r} 0Z"


def box(x, y, w, h, r=0):
    r = min(r, w / 2, h / 2)
    return (
        f"M{x + r} {y}h{w - 2 * r}q{r} 0 {r} {r}v{h - 2 * r}q0 {r} {-r} {r}"
        f"h{2 * r - w}q{-r} 0 {-r} {-r}v{2 * r - h}q0 {-r} {r} {-r}Z"
    )


def poly(points):
    return "M" + " ".join(f"{x:.2f},{y:.2f}" for x, y in points) + "Z"


def star(x, y, r, n=5, ratio=0.55, angle=0):
    def point(i):
        a = pi * (i / n + angle / 180 - 0.5)
        d = r if i % 2 == 0 else r * ratio
        return x + d * cos(a), y + d * sin(a)

    return rounded(list(map(point, range(2 * n))), min(r * 0.1, 5))


def rounded(points, radius=6):
    """Quadratic corner fillets with tangent points on the two adjoining edges."""

    def step(a, b):
        x, y = b[0] - a[0], b[1] - a[1]
        t = min(0.38, radius / max(0.01, (x * x + y * y) ** 0.5))
        return f"{a[0] + x * t:.2f} {a[1] + y * t:.2f}"

    d = ""
    for i, p in enumerate(points):
        d += ("M" if i == 0 else "L") + step(p, points[i - 1])
        d += f"Q{p[0]:.2f} {p[1]:.2f} " + step(p, points[(i + 1) % len(points)])
    return d + "Z"


# One pitch is 40 units. A broad shoulder surrounds the smaller square top.
RELIEF = """<linearGradient id="stud-light" x1=".25" y1="1" x2=".75" y2="0">
<stop stop-color="#fff7fa" stop-opacity=".22"/>
<stop offset=".5" stop-color="#fff" stop-opacity=".301"/>
<stop offset="1" stop-color="#fff" stop-opacity=".55"/>
</linearGradient>
<linearGradient id="stud-shade" x1=".1" y1="1" x2=".86" y2=".06">
<stop stop-color="#40142e" stop-opacity=".12"/>
<stop offset=".74" stop-color="#40142e" stop-opacity="0"/>
</linearGradient>
<linearGradient id="cap-light" x1=".2" y1="1" x2=".76" y2="0">
<stop stop-color="#fff" stop-opacity=".115"/>
<stop offset="1" stop-color="#fff" stop-opacity=".068"/>
</linearGradient>"""

PAD = """<rect x="5.58" y="5.58" width="28.84" height="28.84" rx="6.22" fill="#fff" opacity=".062"/>
<rect x="6" y="6" width="28" height="28" rx="5.8" fill="url(#stud-light)"/>
<rect x="6" y="6" width="28" height="28" rx="5.8" fill="url(#stud-shade)"/>
<path d="M10.1 11.6L12.85 13V26.3Q12.85 27.65 14.2 27.65H27.4L29.75 29.85H12.25Q10.1 29.85 10.1 27.7Z" fill="#76072a" opacity=".188"/>
<rect x="10.2" y="10" width="19.8" height="20" rx="2.3" fill="none" stroke="#58132e" stroke-width="1.75" opacity=".04"/>
<path d="M11.45 12.3V26.5Q11.45 28.7 13.65 28.7H28.4" fill="none" stroke="#781136" stroke-width="3.5" opacity=".096"/>
<path d="M11.55 12.9V26.5Q11.55 28.65 13.7 28.65H27.9" fill="none" stroke="#5e122a" stroke-width="2.1" opacity=".092"/>
<rect x="12.85" y="10.15" width="17.05" height="17.55" rx="1.35" fill="url(#cap-light)"/>
<path d="M12.85 13.3V26Q12.85 27.65 14.5 27.65H27.4" fill="none" stroke="#480e28" stroke-width="1.22" opacity=".074"/>"""

PIXEL = """<g id="pixel-pad">
<path d="M2 2H7.5V7.5H2Z" opacity=".08" fill="#420e21"/>
<path d="M1 1H7V7H1Z" opacity=".15" fill="#fff5dd"/>
<path d="M1 1H7V2H2V6H1Z" opacity=".23" fill="#fff5dd"/>
<path d="M6 2H7V7H1V6H6Z" opacity=".20" fill="#621e28"/>
</g>"""


def tune_relief(markup, percent):
    """Store nominal pigment weights so the offline gallery can retune exports."""

    def tint(m):
        field, base = m.groups()
        value = round(float(base) * percent / 100, 5)
        return f'data-base="{base}" {field}="{value:g}"'

    return re.sub(r'(stop-opacity|opacity)="([.0-9]+)"', tint, markup)


def stud_tile(pitch, pixel=False, offset=(0, 0), cap=0.9):
    # All icons share a centered grid in final canvas coordinates.
    size, pad = (8, PIXEL) if pixel else (40, PAD)
    start = 128 - pitch / 2 + offset[0]
    top = 128 - pitch / 2 + offset[1] + (8 if pixel else 0)
    if not 0 < cap <= 1.1:
        raise ValueError("Cap scale must be positive and no larger than 1.1")
    if not pixel:
        cap *= STUD_SCALE
    if cap != 1:
        margin = size * (1 - cap) / 2
        pad = (
            f'<g transform="translate({margin:g} {margin:g}) scale({cap:g})">{pad}</g>'
        )
    return f'<pattern id="stud" patternUnits="userSpaceOnUse" x="{start:g}" y="{top:g}" width="{pitch}" height="{pitch}" viewBox="0 0 {size} {size}">{pad}</pattern>'


def coverage(body, transform):
    """Replay the painting order as a single luminance mask, excluding ink and glints."""

    def pigment(match):
        field, color = match.groups()
        shade = (
            "black" if color.lower() in {INK, "#fff", "#ffffff", "#512039"} else "white"
        )
        return f'{field}="{shade}"'

    mask = re.sub(r'(fill|stroke)="(#[a-fA-F0-9]+)"', pigment, body)
    return (
        f'<mask id="surface" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256">'
        f'<g transform="{transform}">{mask}</g></mask>'
    )


class Art:
    def __init__(self, pitch=38, remap=None):
        self.body = []
        self.edge = []
        self.shell = []
        self.walls = {}
        self.returns = {}
        self.projected = False
        self.defs = []
        self.pixel = False
        self.grid_offset = (0, 0)
        self.cap = 0.9
        self.keep_clear = []
        self.count = 0
        self.pitch = pitch
        self.remap = remap or {}

    def tone(self, key, index):
        return "#" + RAMPS[self.remap.get(key, key)].split()[index]

    def colour(self, key):
        if key.startswith("#") or key == "none":
            return key
        return self.tone(key, 1)

    def glare(self, x, y, angle=0, size=1):
        """Optional glossy corner. Keep both arms on the same lit surface."""
        self.body.append(
            f'<path fill="#fff" transform="translate({x} {y}) rotate({angle}) scale({size})" d="M-8 -10Q0 -1 4 -1L29 0L5 5Q2 6 1 11L-2 32L-4 6Q-4 2 -8 -10Z"/>'
        )

    def path(self, d, fill, alpha=1, stroke="none", width=0, shift=0):
        return (
            f'<path d="{d}" fill="{self.colour(fill)}" opacity="{alpha}" '
            f'stroke="{self.colour(stroke)}" stroke-width="{width}" transform="translate(0 {shift})"/>'
        )

    def paint(self, d, fill, alpha=1):
        self.body.append(self.path(d, fill, alpha))

    def line(self, d, colour="#fff", w=6, alpha=1):
        self.body.append(self.path(d, "none", alpha, colour, w))

    # Keep older drawings callable. Their local placements are superseded by
    # the single pass in svg(), including drawings that used several methods.
    def texture(self, *args, **kwargs):
        pass

    pads = wrap = texture

    def pixel_pads(self, *args, **kwargs):
        self.pixel = True
        self.cap = 1

    def part(self, d, key, depth=8, stud=1, edge=True, lip=4, plane=None):
        """Draw a solid. Legacy stud and plane parameters cannot change the global grid."""
        i = self.count
        self.count += 1
        depth = round(depth * 0.55)
        if edge:
            for dy in sorted({0, depth / 2, depth}):
                self.edge.append(self.path(d, INK, 1, INK, 20.6, dy))
                self.shell.append(f'<path d="{d}" transform="translate(0 {dy})"/>')
        self.body.append(f'<g id="part-{i}-{key}">')
        if depth > 0:
            self.returns[len(self.body) + depth - 1] = (depth, (d, 0, depth))
            for dy in range(depth, 0, -1):
                self.body.append(self.path(d, self.tone(key, 2), shift=dy))
        self.paint(d, key)
        if lip:
            self.defs.append(f'<clipPath id="mask{i}"><path d="{d}"/></clipPath>')
            self.body.append(f'<g clip-path="url(#mask{i})">')
            self.body.append(
                f'<path fill-rule="evenodd" fill="{self.tone(key, 2)}" transform="translate({-lip * 2.4} {-lip * 3.5})" d="M-60 -60H316V316H-60Z {d}"/>'
            )
            self.body.append("</g>")
        self.body.append("</g>")

    def orb(self, x, y, r, key):
        self.part(oval(x, y, r), key, 0, 0, False, r * 0.11)
        self.paint(
            oval(x - r * 0.24, y - r * 0.26, r * 0.57, r * 0.52),
            self.tone(key, 0),
            0.92,
        )

    def shine(self, x, y, r=11):
        self.paint(star(x, y, r, 4, 0.3), "#fff")

    def raised(
        self, d, face, side, *, offset=(-5, 12), edge=True, outline=11.5, rim=None
    ):
        """Lift a closed face above a shallow, solid return, in drawing units.

        Use edge=False on inset details. An optional rim is (color, inset width).
        The contour follows the swept silhouette, including the underside.
        Studded finishes wrap a compressed row around the visible side.
        """
        dx, dy = offset
        steps = max(1, int(max(abs(dx), abs(dy)) / 2))
        if max(abs(dx), abs(dy)) > 0:
            self.returns[len(self.body) + steps - 1] = (steps, (d, dx, dy))
        for i in range(steps, -1, -1):
            move = f'transform="translate({dx * i / steps:g} {dy * i / steps:g})"'
            if edge and i in (0, steps // 2, steps):
                self.edge.append(
                    f'<path d="{d}" {move} fill="{INK}" stroke="{INK}" stroke-width="{2 * outline:g}"/>'
                )
            fill = self.colour(side if i else face)
            self.body.append(f'<path d="{d}" {move} fill="{fill}"/>')
        if rim:
            colour, width = rim
            tag = f"raised-{self.count}"
            self.count += 1
            self.defs.append(f'<clipPath id="{tag}"><path d="{d}"/></clipPath>')
            self.body.append(
                f'<path d="{d}" clip-path="url(#{tag})" fill="none" stroke="{self.colour(colour)}" stroke-width="{width * 2:g}"/>'
            )

    def extrude(
        self, points, face, side, bottom, *, offset=(-7, 11), radius=2, outline=11
    ):
        """Front-facing clockwise block profile with a visible side and underside.

        Supply coordinates in drawing units. The lower left offset must be
        smaller than the gaps between legs. Returns the front path for trim.
        """
        if self.projected:
            raise ValueError("Use either explicit panels or automatic extrusion")
        dx, dy = offset
        if dx >= 0 or dy <= 0:
            raise ValueError("Extrusion goes down and left in SVG coordinates")
        front = rounded(points, radius)
        back = rounded([(x + dx, y + dy) for x, y in points], radius)
        self.walls[len(self.body)] = None
        self.paint(back, bottom)
        # Join the two silhouettes with the exposed wall of each edge.
        for (x, y), (u, v) in zip(points, points[1:] + points[:1]):
            if (u - x) * dy - (v - y) * dx >= 0:
                continue
            wall = rounded(
                [(x, y), (u, v), (u + dx, v + dy), (x + dx, y + dy)], min(1, radius)
            )
            self.walls[len(self.body)] = (wall, x, y, u, v, dx, dy)
            self.paint(wall, side if abs(v - y) > abs(u - x) else bottom)
        self.paint(front, face)
        # A single ink contour around the projected volume includes the feet.
        for i in range(5):
            self.edge.append(
                f'<path d="{front}" fill="{INK}" stroke="{INK}" stroke-width="{2 * outline}" transform="translate({dx * i / 4} {dy * i / 4})"/>'
            )
        return front

    def align_grid(self, start, end, angle, inset=0):
        """Center columns on the lip and place a row boundary along its left seam."""
        x, y = start
        u, v = end
        t = radians(angle)
        a, b = 0.969 * cos(t), 0.969 * sin(t)
        self.grid_offset = (
            ((x + u) / 2 - 128) * a - ((y + v) / 2 - 128) * b,
            (x - 128) * b + (y + inset - 128) * a + self.pitch / 2,
        )

    def project(self, path, start, end, step, *, design_pitch=38):
        """Project one shared tile across a panel. Supply all visible panels.
        Step is one row into depth at design_pitch. Later paint covers the studs.
        """
        if self.walls and not self.projected:
            raise ValueError("Use either explicit panels or automatic extrusion")
        x, y = start
        u, v = end
        dx, dy = step
        if design_pitch <= 0 or abs((u - x) * dy - (v - y) * dx) < 1e-6:
            raise ValueError("A panel needs a positive pitch and two independent axes")
        self.projected = True
        scale = self.pitch / design_pitch
        self.walls[len(self.body)] = (path, x, y, u, v, dx * scale, dy * scale)
        self.body.append("")  # Keep this panel below subsequent hardware and glare.

    def wall_texture(self, info, angle, tag):
        """Fold one strip of the front pattern along a visible edge."""
        wall, x, y, u, v, dx, dy = info
        # Use the final canvas position along the fold, without changing pitch.
        t = radians(angle)
        a, b = 0.969 * cos(t), 0.969 * sin(t)
        sx = 128 + (x - 128) * a - (y - 128) * b
        sy = 128 + (x - 128) * b + (y - 128) * a
        du, dv = (u - x) * a - (v - y) * b, (u - x) * b + (v - y) * a
        pitch = self.pitch
        # A source tile spans one pitch along the edge and exactly the
        # extrusion vector across it. Orient the lit corner toward the face.
        if abs(du) >= abs(dv):
            tx = sx
            ty = 128 + self.grid_offset[1] + (8 if self.pixel else 0) - pitch / 2
            matrix = ((u - x) / du, (v - y) / du, dx / pitch, dy / pitch)
        else:
            tx = 128 + self.grid_offset[0] + pitch / 2
            ty = sy
            matrix = (-dx / pitch, -dy / pitch, (u - x) / dv, (v - y) / dv)
        values = " ".join(f"{n:.8g}" for n in matrix)
        # Clip before projecting. The front paint later hides any return at a notch.
        transform = f"translate({x} {y}) matrix({values} 0 0) translate({-tx} {-ty})"
        clip = f'<clipPath id="{tag}"><path d="{wall}"/></clipPath>'
        fill = (
            f'<g data-studs="edge" clip-path="url(#{tag})">'
            f'<rect x="-128" y="-128" width="512" height="512" fill="url(#stud)" transform="{transform}"/></g>'
        )
        return clip, fill

    def raised_texture(self, info, angle, tag, relief):
        """Wrap a row along the actual contour using slices of the swept path.

        The displacement between two copies gives the local depth even on an
        arc. Each slice samples the same front columns at its own depth.
        """
        steps, (d, dx, dy) = info
        t = radians(angle)
        c, s = 0.969 * cos(t), 0.969 * sin(t)
        ux, uy = c * dx - s * dy, s * dx + c * dy
        # At the return, follow front columns below the face or rows beside it.
        vertical = abs(uy) >= abs(ux)
        shift = ux if vertical else uy
        origin = (
            self.grid_offset[0] if vertical else self.grid_offset[1] + 8 * self.pixel
        )
        pitch = self.pitch
        width = pitch * self.cap * (0.75 if self.pixel else 0.7 * STUD_SCALE)
        inverse = f"translate(128 128) rotate({-angle}) scale({1 / 0.969:.8g})"
        turn = "" if vertical else "rotate(90)"
        defs = [f'<path id="{tag}" d="{d}"/>']
        # Bound the highlights by the exact same silhouettes as the painted side.
        limits = "".join(
            f'<use xlink:href="#{tag}" x="{dx * i / steps:g}" y="{dy * i / steps:g}"/>'
            for i in range(1, steps + 1)
        )
        defs.append(f'<clipPath id="{tag}-side">{limits}</clipPath>')
        layers = []
        # The shoulder spans the side. The cap and its dark step sit inside it.
        for n, (lo, hi, span, tint, strength) in enumerate(
            (
                (0.16, 0.84, 1, "#fff8fa", 0.32),
                (0.62, 0.74, 0.67, "#510e2a", 0.27),
                (0.25, 0.62, 0.61, "#fff", 0.17),
                (0.16, 0.26, 0.93, "#fff", 0.25),
            )
        ):
            if not self.pixel:
                lo = 0.5 + (lo - 0.5) * STUD_SCALE
                hi = 0.5 + (hi - 0.5) * STUD_SCALE
            key = f"{tag}-{n}"
            defs.append(
                f'<mask id="{key}" maskUnits="userSpaceOnUse" x="-20" y="-20" width="296" height="296">'
                f'<use xlink:href="#{tag}" x="{dx * hi:g}" y="{dy * hi:g}" fill="#fff"/>'
                f'<use xlink:href="#{tag}" x="{dx * lo:g}" y="{dy * lo:g}" fill="#000"/></mask>'
            )
            x = (origin + shift * (lo + hi) / 2) % pitch - 384 // pitch * pitch
            w = width * span
            layers.append(
                f'<g mask="url(#{key})"><path transform="{inverse} {turn}" d="M{x - w / 2:g} 0h768" '
                f'stroke="{tint}" stroke-dasharray="{w:g} {pitch - w:g}" stroke-width="448" '
                f'stroke-linecap="butt" opacity="{strength}"/></g>'
            )
        pads = tune_relief("".join(layers), relief)
        return "".join(
            defs
        ), f'<g data-studs="edge" clip-path="url(#{tag}-side)">{pads}</g>'

    def fold_edges(self, angle, relief):
        """Composite each wall before foreground paint, and remove it from the flat pass."""
        layers, mask, clips = [], [], []
        # Explicit panels replace auto wrapping on earlier geometry.
        last_panel = max(self.walls, default=-1) if self.projected else -1
        for i, layer in enumerate(self.body):
            layers.append(layer)
            if i in self.returns and i > last_panel:
                steps, _ = self.returns[i]
                clip, fill = self.raised_texture(
                    self.returns[i], angle, f"return-{i}", relief
                )
                clips.append(clip)
                layers.append(fill)
                mask.append(layer)
                mask[-steps:] = [
                    re.sub(r'fill="[^"]+"', 'fill="#040435"', part)
                    for part in mask[-steps:]
                ]
                continue
            if i not in self.walls:
                mask.append(layer)
                continue
            mask.append(re.sub(r'fill="[^"]+"', 'fill="#040435"', layer))
            if self.walls[i] is not None:
                clip, fill = self.wall_texture(self.walls[i], angle, f"fold-{i}")
                clips.append(clip)
                layers.append(fill)
        return "\n".join(layers), "\n".join(mask), "".join(clips)

    def rim(self, transform):
        """Subtract two short offsets from the whole silhouette, never each seam."""
        if self.pixel or not self.shell:
            return "", ""
        defs = f'<g id="shell" transform="{transform}">{"".join(self.shell)}</g>'
        layers = ""
        for name, dx, dy, color, strength in (
            ("light", 3, 4, "#fffce0", 0.25),
            ("shade", -4, -7, "#340f40", 0.155),
        ):
            defs += (
                f'<mask id="rim-{name}" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256">'
                '<use xlink:href="#shell" fill="#fff"/>'
                f'<use xlink:href="#shell" x="{dx}" y="{dy}" fill="#000"/></mask>'
            )
            layers += f'<rect width="256" height="256" mask="url(#rim-{name})" fill="{color}" opacity="{strength}"/>'
        return defs, layers

    def svg(self, title, outline=True, studs=True, angle=0, relief=DEFAULT_RELIEF):
        transform = (
            f"translate(128 128) rotate({angle}) scale(.969) translate(-128 -128)"
        )
        body = "\n".join(self.body)
        rim_defs, rim = self.rim(transform)
        patterns = overlay = ""
        if studs:
            # Mask IDs are unnecessary. Reuse clip paths from the main defs.
            front, clips = body, ""
            # A raised face and its narrow sides rotate as one. Explicit panels
            # and block extrusions already have a local projection.
            tilt = angle if not (self.pixel or self.projected or self.walls) else 0
            if self.walls or self.returns:
                body, front, clips = self.fold_edges(angle - tilt, relief)
            mask = ""
            if not self.projected:
                mask = coverage(re.sub(r' id="[^"]+"', "", front), transform)
                if self.keep_clear:
                    exclusions = "".join(
                        f'<path fill="black" d="{d}"/>' for d in self.keep_clear
                    )
                    mask = mask.replace("</mask>", exclusions + "</mask>")
                overlay = (
                    '<g data-studs="1" mask="url(#surface)">'
                    f'<rect x="-64" y="-64" width="384" height="384" transform="rotate({tilt} 128 128)" fill="url(#stud)"/></g>'
                )
            tile = stud_tile(self.pitch, self.pixel, self.grid_offset, self.cap)
            patterns = (
                tune_relief(("" if self.pixel else RELIEF) + tile, relief)
                + mask
                + clips
            )
        outline_group = (
            '<g id="outline">' + "".join(self.edge) + "</g>" if outline else ""
        )
        return f"""<svg xmlns:xlink="http://www.w3.org/1999/xlink" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256" stroke-linejoin="round" stroke-linecap="round">
<title>{escape(title)}</title>
<defs>{patterns}{"".join(self.defs)}{rim_defs}</defs>
<g transform="{transform}">
{outline_group}
<g id="art">{body}</g>
</g>{rim}{overlay}</svg>"""
