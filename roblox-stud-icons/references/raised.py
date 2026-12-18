"""Trail • raised faces and small enamel details. 256 units, 55% relief."""

from math import cos, radians, sin

from ink import INK, box, oval, rounded

PITCH = 38


def spot(cx, cy, rx, ry, angle):
    """Rotated ellipse made of two SVG arcs."""
    t = radians(angle)
    dx, dy = rx * cos(t), rx * sin(t)
    return (
        f"M{cx - dx:g} {cy - dy:g}a{rx} {ry} {angle} 1 0 {2 * dx:g} {2 * dy:g}"
        f"a{rx} {ry} {angle} 1 0 {-2 * dx:g} {-2 * dy:g}Z"
    )


def camera(a):
    a.cap = 0.91
    # A silver shell with one broad strip of charcoal grip.
    shutter = box(48, 50, 36, 24, 9)
    a.raised(shutter, "#ff4168", "#c61d42", offset=(-6, 5))
    shell = (
        "M58 65H96L104 46Q108 35 119 35H164Q174 35 178 46L185 65H212"
        "Q232 65 232 84V177Q232 196 212 196H55Q37 196 37 178V85Q37 65 58 65Z"
    )
    a.raised(shell, "#d6e7f0", "#88a4b3", offset=(-17, 12))
    a.paint(
        "M20 99Q20 86 26 82L43 70Q37 77 37 89V175Q37 190 47 194L28 205Q20 202 20 190Z",
        "#abc2cf",
    )
    a.paint(
        "M37 80Q40 65 57 65H96L106 43Q109 35 120 35H163Q171 35 175 41H125Q114 41 111 49L103 71H58Q45 71 37 85Z",
        "#eef8ff",
    )
    a.paint("M37 102H232V159H37Z", "#323c4b")
    a.paint("M20 114L37 102V159L20 171Z", "#151c2a")
    a.paint("M37 102H232V106H37Z", "#465060")
    a.align_grid((37, 65), (232, 65), -5)
    a.project(
        "M20 99Q20 86 26 82L43 70Q37 77 37 89V175Q37 190 47 194L28 205Q20 202 20 190Z",
        (37, 65),
        (37, 200),
        (-17, 12),
    )
    a.project("M31 205L47 194L219 195L202 207H39Z", (37, 196), (232, 196), (-17, 12))
    a.project(shell, (37, 65), (232, 65), (0, 39))
    a.raised(box(188, 75, 33, 19, 5), "#ffdb2b", "#e69c31", offset=(-2, 3), edge=False)
    a.paint(box(191, 76, 22, 4, 2), "#fff293")
    # Raised ferrule, inset black seal and convex blue glass.
    a.raised(oval(137, 130, 53), "#f6fcff", "#93aebe", offset=(-7, 6), edge=False)
    a.paint(oval(137, 132, 49), "#dfeef5")
    a.paint(oval(137, 130, 40), "#27364a")
    a.paint(oval(137, 131, 34), "#2267ee")
    a.paint(oval(134, 127, 31), "#1bb9ff")
    a.paint(oval(130, 124, 26), "#24caff")
    a.paint(spot(125, 117, 11, 7, -46), "#fff")
    a.paint("M89 114Q99 81 137 79Q113 84 100 98Z", "#fff")


def mushroom(a):
    a.cap = 0.9
    stem = "M82 146H174C173 174 184 194 184 206C184 232 73 231 73 206C73 195 83 168 82 146Z"
    a.raised(stem, "#ffbb88", "#ed8b53", offset=(-4, 6))
    a.paint("M77 211Q143 218 177 181L184 205Q185 220 147 223Q87 227 77 211Z", "#ffa669")
    a.paint("M81 151H174L178 178Q128 189 79 178Z", "#ea7f43")
    cap = "M29 122C41 62 78 24 134 24C191 24 226 69 233 122C240 150 209 160 136 161C63 162 20 153 29 122Z"
    a.raised(cap, "#fb3057", "#a60b39", offset=(-9, 14), rim=("#ff849d", 4))
    a.paint("M121 156Q194 145 213 83Q230 110 229 130Q226 153 151 156Z", "#de1747")
    a.paint("M38 98Q72 18 151 30Q84 38 38 98Z", "#ff6479")
    for x, y, w, h, t in [
        (70, 70, 18, 11, -34),
        (137, 67, 27, 21, -16),
        (88, 122, 23, 16, -9),
        (193, 111, 22, 18, -70),
    ]:
        a.raised(spot(x, y, w, h, t), "#f1fbff", "#b2d6ee", offset=(-2, 5), edge=False)
        # The enamel spot is smooth, like the clear inset on the camera.
        a.paint(spot(x, y, w, h, t), "#fff", 0.78)
    a.paint(spot(67, 69, 12, 7, -34), "#fff")


def treasure_map(a):
    a.cap = 0.92
    a.body.append('<g transform="translate(5 -2)">')
    a.edge.append('<g transform="translate(5 -2)">')
    sheet = rounded(
        [
            (26, 49),
            (92, 66),
            (127, 58),
            (138, 64),
            (144, 54),
            (157, 50),
            (224, 67),
            (224, 148),
            (216, 155),
            (224, 162),
            (226, 203),
            (157, 187),
            (92, 204),
            (68, 198),
            (60, 188),
            (51, 195),
            (26, 187),
            (26, 110),
            (35, 105),
            (26, 96),
        ],
        5,
    )
    a.raised(sheet, "#ffd18a", "#b76c32", offset=(-6, 13))
    a.defs.append(f'<clipPath id="paper"><path d="{sheet}"/></clipPath>')
    a.body.append('<g clip-path="url(#paper)">')
    a.paint("M18 31H92V221H18Z", "#ffe7b5")
    a.paint("M92 30H157V218H92Z", "#ffb467")
    a.paint("M92 65L96 68V202L92 205Z", "#ed9858")
    a.paint("M157 50L161 52V187H157Z", "#ffe0a2")
    a.paint("M26 55L92 72V76L26 59Z", "#fff4d8", 0.6)
    a.body.append("</g>")
    a.align_grid((26, 49), (92, 66), -7)
    a.defs.append(
        f'<clipPath id="paper-back"><path d="{sheet}" transform="translate(-6 13)"/></clipPath>'
    )
    a.body.append('<g clip-path="url(#paper-back)">')
    a.project("M20 63L26 52V186L20 199Z", (26, 49), (26, 187), (-6, 13))
    a.project(
        "M20 199L26 186L51 194L60 187L68 197L92 203L157 186L225 202L219 215L151 200L86 216L64 211L55 201L45 207Z",
        (26, 187),
        (92, 204),
        (-6, 13),
    )
    a.body.append("</g>")
    a.body.append('<g clip-path="url(#paper)">')
    for l, r, j in [(25, 92, 9), (92, 157, -10), (157, 227, 9)]:
        a.project(box(l, 39, r - l, 180), (l, 50), (l, 201), (34, j))
    a.body.append("</g>")
    for d in [
        "M48 166L52 157",
        "M62 145L72 143",
        "M86 148L95 153",
        "M109 159L119 159",
        "M134 154L141 148",
        "M148 134L152 124",
    ]:
        a.line(d, "#753617", 7.5)
    cross = rounded(
        [
            (166, 91),
            (179, 80),
            (190, 92),
            (202, 82),
            (213, 95),
            (201, 106),
            (211, 118),
            (198, 129),
            (187, 117),
            (175, 128),
            (164, 115),
            (176, 104),
        ],
        2.7,
    )
    a.raised(cross, "#fc3156", "#be123b", offset=(-4, 5), edge=False)
    a.paint("M166 91L179 80L190 92L179 85L170 94Z", "#ff6980")

    a.body.append("</g>")
    a.edge.append("</g>")


def axolotl(a):
    a.cap = 0.88
    # The pink fans rise behind the head. Each has three separate lobes.
    for sign in (1, -1):

        def p(x, y, sign=sign):
            return (128 + sign * (x - 128), y)

        for x, y, w, h, t in [
            (73, 86, 36, 14, 59),
            (51, 126, 31, 14, 28),
            (53, 167, 30, 13, -13),
        ]:
            gill = spot(*p(x, y), w, h, t * sign)
            a.raised(gill, "#f24380", "#d92c72", offset=(0, 5))
            a.paint(spot(*p(x, y), w * 0.82, h * 0.55, t * sign), "#ff8bb4")
    face = "M51 139C51 93 84 78 129 78C176 78 204 97 204 140C204 177 175 199 127 199C81 199 51 178 51 139Z"
    a.raised(face, "#ff98c5", "#e05090", offset=(0, 6))
    a.paint("M73 183Q181 211 199 111C217 167 180 201 126 199Q91 199 73 183Z", "#f874a9")
    a.paint(oval(128, 169, 51, 20), "#ffd4e5")
    for x in (89, 167):
        a.paint(oval(x, 140, 10.8, 13.5), INK)
        a.paint(oval(x - 3, 135, 3.6), "#fff")
    a.line("M109 163Q127 180 147 163", INK, 5.8)
    a.paint("M77 103Q86 104 102 95Q92 102 92 115Q89 105 77 103Z", "#fff")


def hourglass(a):
    a.cap = 0.9
    lower = oval(128, 205, 70, 21)
    a.raised(lower, "#ff7955", "#ed4521", offset=(0, 10))
    a.paint(oval(128, 208, 53, 14), "#c7401a")
    glass = (
        "M68 52H188C189 91 177 112 139 127C173 140 188 160 188 201"
        "C188 223 68 223 68 201C68 160 83 140 117 127C79 112 67 90 68 52Z"
    )
    a.raised(glass, "#22caff", "#82e3ff", offset=(0, 2), rim=("#c5f8ff", 5))
    a.paint("M73 63H183L181 79Q135 89 75 79Z", "#0c9fcf", 0.7)
    a.paint(
        "M83 96Q129 85 172 101Q158 116 132 126L129 158L125 126Q97 115 83 96Z", "#ffbe88"
    )
    a.paint(
        "M74 199C75 184 102 166 128 166C154 166 181 184 182 199C183 214 74 214 74 199Z",
        "#ffc38c",
    )
    a.paint(spot(104, 98, 13, 17, -39), "#fff")
    a.raised(oval(128, 43, 70, 22), "#ff784e", "#ec4824", offset=(0, 14))
    a.paint(oval(128, 43, 49, 13), "#d54019")
    a.paint("M80 42Q84 28 128 30Q170 29 176 44Q156 27 80 42Z", "#bf3618")
    a.paint("M61 39Q72 22 126 22Q84 26 61 39Z", "#ffad89")


ICONS = {
    "camera": ("Explore", -5, camera),
    "mushroom": ("Forage", -7, mushroom),
    "treasure-map": ("Explore", -7, treasure_map),
    "axolotl": ("Pets", -5, axolotl),
    "hourglass": ("Boosts", 0, hourglass),
}
