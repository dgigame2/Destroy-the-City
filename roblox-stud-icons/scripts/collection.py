"""Original vector drawings. Each function paints back to front on a 256-unit tile."""

from math import cos, pi, sin

from ink import INK, box, oval, poly, rounded, star

ICONS = {}


def icon(group, angle=0):
    def register(fn):
        ICONS[fn.__name__.replace("_", "-")] = (group, angle, fn)
        return fn

    return register


def badge(a, x, y, r, key="gold"):
    a.part(star(x, y, r), key, 5, edge=False, lip=2)
    a.paint(
        poly(
            [
                (x, y - r),
                (x, y),
                (x - r * 0.95, y - r * 0.31),
                (x - r * 0.32, y - r * 0.44),
            ]
        ),
        "#fff",
        0.35,
    )


def eye(a, x, y, r=11):
    a.paint(oval(x, y, r, r * 1.22), INK)
    a.paint(oval(x - r * 0.28, y - r * 0.46, r * 0.36), "#fff")


@icon("Rewards", -4)
def parcel(a):
    a.part(
        "M35 96L221 90V184Q221 191 212 194L119 225Q113 227 106 224L42 194Q35 191 35 182Z",
        "rose",
        0,
        edge=True,
        lip=0,
    )
    a.part("M35 106L112 132V226L42 194Q35 191 35 182Z", "rose", 0, edge=False, lip=0)
    a.paint("M35 103L112 129V226L42 194Q35 191 35 182Z", a.tone("rose", 2))
    a.paint("M35 102H221V128L112 159L35 122Z", a.tone("rose", 3), 0.38)
    a.part("M36 125L69 139V205L41 194Q35 191 36 181Z", "rose", 0, edge=False, lip=0)
    a.paint("M36 125L69 139V205L41 194Q35 191 36 181Z", a.tone("rose", 2), 0.5)
    a.part("M70 120L92 129V217L70 207Z", "honey", 0, edge=False, lip=0)
    a.part("M152 125L184 115V206L152 216Z", "gold", 0, edge=False, lip=0)
    a.part(
        "M25 80L230 79V110Q230 118 224 120L113 151L31 116Q25 114 25 108Z",
        "rose",
        0,
        edge=True,
        lip=0,
    )
    a.paint("M25 80L113 114V151L31 116Q25 114 25 108Z", a.tone("rose", 2))
    a.part("M25 80L137 51L230 79L113 118Z", "gum", 0, edge=False, lip=0)
    a.part("M57 94L84 104V139L57 127Z", "honey", 0, edge=False, lip=0)
    a.part("M151 105L187 93V130L151 140Z", "gold", 0, edge=False, lip=0)
    a.part(
        "M114 80C87 10 44 15 48 52Q50 81 113 94Q186 93 197 57C208 20 146 5 114 80Z",
        "gold",
        0,
        edge=True,
        lip=3,
    )
    a.paint("M99 75C43 72 58 17 99 75ZM136 74C173 17 201 69 136 74Z", "honey")
    a.paint(
        "M104 82L77 93L55 132L78 126L88 148L110 95Z M125 83L162 90L185 126L163 124L155 145L123 94Z",
        "honey",
    )
    a.paint(
        "M104 82L77 93L55 132L78 119L88 137L110 95Z M125 83L162 90L185 126L161 116L155 135L123 94Z",
        "gold",
    )
    a.part(
        "M91 76Q92 60 111 61Q129 59 136 74L135 94Q119 106 100 100Q89 97 91 76Z",
        "gold",
        0,
        edge=False,
        lip=2,
    )
    a.paint("M26 80L55 92L31 88L26 110Z", "#fff")
    a.paint("M111 192L119 222L139 219L112 226Z", "#fff")


@icon("Canopy", 7)
def fox(a):
    a.part(
        "M41 112C34 90 26 48 38 32Q50 19 102 65Q133 57 158 65Q212 20 221 34Q232 54 215 114Q222 123 230 142Q235 152 216 153Q228 174 212 183Q129 244 44 184Q27 172 39 154Q19 152 25 141Z",
        "honey",
        1,
        edge=True,
        lip=5,
    )
    a.paint(
        "M53 55Q49 65 61 102Q73 85 89 80Q75 66 53 55ZM202 55Q207 65 195 102Q183 85 167 80Q181 66 202 55Z",
        "wood",
    )
    a.part(
        "M31 150Q76 132 112 162Q127 171 143 162Q184 131 225 150L211 154Q224 171 209 182Q128 238 46 182Q30 172 43 155Z",
        "cream",
        0,
        edge=False,
        lip=3,
    )
    a.paint("M61 103L57 67L81 84Z M195 103L199 67L175 84Z", "#ff8452")
    a.paint("M103 179Q128 197 153 179Q138 209 103 179Z", a.tone("cream", 0))
    for x in (84, 170):
        eye(a, x, 131, 12)
    a.paint("M112 162Q130 156 145 163Q148 171 128 183Q106 172 112 162Z", INK)
    a.paint("M115 167L132 163Q114 161 115 167Z", "#fff")
    a.paint("M41 39Q46 29 75 53Q57 44 47 46L43 67Z", a.tone("cream", 0))


@icon("Boosts", 12)
def elixir(a):
    a.part(box(97, 21, 62, 59, 13), "wood", 0, edge=True, lip=3)
    a.part(
        "M90 64H166V88C248 127 220 224 144 224H113C32 224 8 122 90 88Z",
        "ice",
        0,
        edge=True,
        lip=6,
    )
    a.part(
        "M58 145Q82 121 123 135Q166 146 195 125C227 213 100 237 65 183Q55 166 58 145Z",
        "grape",
        0,
        edge=False,
        lip=4,
    )
    a.paint(
        "M58 145Q86 118 127 133T195 125Q189 157 121 145Q95 136 58 145Z",
        a.tone("grape", 0),
    )
    a.part(box(73, 53, 110, 33, 14), "snow", 1, edge=True, lip=3)
    a.paint("M66 119C75 102 103 94 96 107Q82 126 68 129Q62 128 66 119Z", "#fff")
    a.orb(157, 171, 14, "gum")
    a.orb(118, 183, 8, "gum")


@icon("Rewards", -15)
def sun_coin(a):
    a.part(oval(119, 126, 88, 99), "honey", 0, edge=True, lip=5)
    a.part(oval(138, 124, 87, 99), "gold", 0, edge=True, lip=3)
    a.part(oval(139, 125, 67, 78), "honey", 0, edge=False, lip=0)
    a.paint(oval(139, 125, 67, 78), a.tone("honey", 2), 0.50)
    a.paint(oval(145, 131, 60, 70), a.tone("honey", 1), 0.46)
    a.part(star(141, 125, 61, 6, 0.62), "gold", 0, edge=False, lip=0)
    a.paint("M135 68L141 124L99 96L118 96Z", "#fff090", 0.62)
    a.paint("M74 71Q90 40 128 34Q105 42 91 62Q79 81 74 71Z", "#fff")


@icon("Canopy", -6)
def tree(a):
    root = "M97 134H157Q148 187 187 208Q198 216 179 221Q130 229 78 221Q61 218 75 207Q104 188 97 134Z"
    a.part(root, "wood", 5, lip=3)
    a.paint("M96 145H161L166 190Q134 178 92 195Z", a.tone("wood", 2))
    d = "M60 87C53 43 96 18 134 31C165 22 201 46 197 83C243 95 244 159 201 171Q180 179 160 166Q124 193 95 168C69 186 22 169 23 132Q22 100 60 87Z"
    a.part(d, "pine", 6, lip=6)
    a.paint(
        "M27 117C31 96 47 90 60 87Q60 78 61 70L191 68L197 83Q228 94 231 121Q217 103 183 108Q139 142 84 110Q53 135 27 117Z",
        a.tone("pine", 2),
    )
    a.paint(
        "M60 87C53 43 96 18 134 31C165 22 201 46 197 83Q187 101 167 96Q122 121 87 95Q70 98 60 87Z",
        "leaf",
    )
    a.paint(
        "M27 117Q43 82 80 93L117 123Q71 165 27 135Z M133 119L187 86Q222 84 231 121Q203 147 165 128L134 143Z",
        a.tone("pine", 0),
    )
    a.paint("M88 104Q131 80 166 108C179 161 80 168 88 104Z", "leaf")
    for x, y in [(68, 120), (128, 83), (190, 120)]:
        a.paint(oval(x + 1, y + 5, 15), a.tone("pine", 2), 0.57)
        a.orb(x, y, 14, "rose")


@icon("Rewards", 7)
def prism(a):
    a.part(
        rounded(
            [(20, 103), (62, 56), (125, 35), (188, 52), (236, 101), (132, 218)], 10
        ),
        "blue",
        0,
        edge=True,
        lip=0,
    )
    a.part("M22 101L64 55L124 35L186 51L234 101L141 128Z", "ice", 0, edge=False, lip=0)
    a.paint("M23 102L64 55L83 88L141 128Z", a.tone("blue", 0))
    a.part("M141 127L233 101L132 216Z", "blue", 0, edge=False, lip=0)
    a.paint("M141 127L233 101L132 216Z", a.tone("blue", 3), 0.36)
    a.paint("M82 88L64 55L125 35L186 51L179 83Z", "blue")
    a.paint("M71 85L82 88L70 64L86 84L116 85L87 91L95 106L81 92L53 98Z", "#fff")


@icon("Winter", -5)
def holiday_fir(a):

    a.part(box(99, 163, 58, 62, 12), "wood", 6)
    for y, w in [(187, 100), (146, 79), (105, 56)]:
        a.part(
            f"M128 {y - 89}Q{128 + w * 0.57} {y - 26} {128 + w} {y}Q{128 + w * 0.68} {y + 20} {128 + w * 0.39} {y + 8}Q128 {y + 30} {128 - w * 0.39} {y + 8}Q{128 - w * 0.7} {y + 20} {128 - w} {y}Q{128 - w * 0.48} {y - 35} 128 {y - 89}Z",
            "leaf",
            9,
        )
    for x, y, k in [
        (78, 177, "rose"),
        (141, 183, "gold"),
        (181, 155, "grape"),
        (112, 139, "blue"),
        (154, 111, "rose"),
        (108, 91, "gum"),
    ]:
        a.orb(x, y, 12, k)
    a.part(star(128, 57, 41), "gold", 6)
    a.paint("M128 24L135 50L157 52L129 60L105 73L113 54Z", "#ffe352")
    a.paint("M105 51L117 48L126 31L120 52L107 55Z", "#fff")


@icon("Menus", -6)
def pack(a):
    a.part("M86 54C78 3 155 4 156 49L136 53C137 26 103 29 106 51Z", "wood", 3)
    side = "M26 104Q25 55 76 45Q145 29 188 55L90 223L39 201Q26 195 26 179Z"
    a.part(side, "blue", 0, lip=3)
    a.paint("M28 99Q35 59 82 57L145 63L95 219L39 197Q26 193 26 177Z", a.tone("blue", 2))
    face = "M78 105C75 46 197 23 214 95Q225 137 226 177Q227 196 204 201L105 225Q78 229 78 203Z"
    a.part(face, "ice", 0, lip=4)
    a.paint("M78 101L214 92L219 126Q196 141 78 161Z", a.tone("blue", 2), 0.9)
    a.paint("M91 147L204 120L205 147L91 173Z", a.tone("ice", 2))
    flap = "M76 113Q63 67 125 54C177 42 204 52 216 87L219 103Q216 117 103 138Q80 141 76 113Z"
    a.part(flap, "mint", 4, edge=False, lip=3)
    a.paint("M74 92Q80 62 125 54Q185 39 205 66Q129 61 74 92Z", a.tone("mint", 0))
    pocket = "M93 170Q94 155 111 151L193 132Q213 130 214 147L218 177Q219 190 201 195L117 215Q93 218 93 198Z"
    a.part(pocket, "blue", 5, edge=False, lip=3)
    a.line("M110 169L195 149", "#1b5fb9", 6)
    a.paint("M175 154L187 151L191 173L177 177Z", "gold")
    pouch = "M21 148Q20 131 36 136L63 149Q72 152 71 165L70 199Q70 213 56 207L29 194Q21 190 21 180Z"
    a.part(pouch, "blue", 0, edge=True, lip=3)
    a.paint("M21 148Q20 131 36 136L63 149Q72 152 71 165V172L21 150Z", "ice")
    a.part(
        "M125 118Q124 111 133 109L158 104Q166 102 167 111L170 135Q171 141 164 143L138 149Q130 150 129 143Z",
        "gold",
        4,
        edge=False,
        lip=2,
    )
    a.paint("M138 120L157 116L159 126L140 130Z", "#b5571a")
    a.paint("M130 115L150 110L134 117L132 132Z", "#fff")


@icon("Canopy", 20)
def acorn(a):
    a.part("M52 97H204Q211 192 144 211Q128 230 112 211Q44 192 52 97Z", "honey", 6)
    a.paint("M55 115L204 101L203 132Q108 119 56 148Z", "#8c273a", 0.34)
    a.part("M115 75Q113 44 131 24Q144 13 159 33Q138 50 140 75Z", "wood", 4)
    a.part("M142 63Q148 21 212 29Q192 80 142 63Z", "leaf", 6)
    a.part("M35 108Q37 52 123 55Q211 49 222 108L212 121Q129 108 45 121Z", "wood", 9)
    a.paint("M50 105Q55 77 91 68Q67 81 64 94Q57 106 50 105Z", "#ffe0a2")


@icon("Canopy", -11)
def hatch(a):
    a.part(
        "M128 24C186 24 248 161 192 204C161 233 94 233 62 204C7 152 77 24 128 24Z",
        "snow",
        9,
    )
    a.paint(
        "M44 146L85 171L105 146L129 171L163 126L181 150L211 129Q230 224 128 224Q44 225 44 146Z",
        "ice",
    )
    for x, y, r in [(90, 101, 18), (151, 74, 16), (168, 108, 8), (122, 191, 10)]:
        a.paint(oval(x, y, r), "mint" if y < 140 else "snow")
    a.paint("M64 91Q78 49 110 39Q97 46 80 80Q73 94 64 91Z", "#fff")


@icon("Canopy", -12)
def paw(a):
    toes = [
        "M39 73C61 67 83 117 64 135C40 155 5 85 39 73Z",
        "M92 25C127 20 134 95 96 96C60 97 54 29 92 25Z",
        "M164 25C199 29 196 97 159 96C122 96 129 20 164 25Z",
        "M217 73C251 85 216 155 192 135C173 117 195 67 217 73Z",
    ]
    for d in toes:
        a.part(d, "gum", 6, lip=3)
    pad = "M128 110C156 110 158 129 179 144C230 182 200 236 157 221Q128 210 99 221C56 236 26 182 77 144C98 129 100 110 128 110Z"
    a.part(pad, "rose", 7, lip=5)
    a.paint("M69 173Q76 152 95 145Q102 150 81 170Q70 180 69 173Z", "#ffffff", 0.85)


@icon("Canopy", 7)
def leaf(a):
    a.part(
        "M41 193L62 173C30 69 105 69 209 25Q222 68 214 92L188 114L212 109C198 179 140 222 83 196L55 221Q35 216 41 193Z",
        "pine",
        8,
    )
    a.part("M62 173C33 73 113 64 209 25Q153 113 62 173Z", "leaf", 4)
    a.line("M54 204Q122 138 175 79M109 148L108 110M125 134L161 135", "#e1ff87", 9)


@icon("Canopy", -8)
def butterfly(a):
    for side in (-1, 1):

        def points(pts, side=side):
            return rounded([(128 + side * x, y) for x, y in pts], 19)

        a.part(
            points([(5, 126), (77, 118), (85, 180), (60, 209), (32, 202), (8, 158)]),
            "grape",
            8,
        )
        a.part(
            points(
                [
                    (1, 123),
                    (48, 58),
                    (94, 36),
                    (105, 87),
                    (92, 126),
                    (65, 145),
                    (4, 142),
                ]
            ),
            "gum",
            9,
        )
        a.part(
            points([(26, 125), (76, 66), (82, 105), (64, 124)]), "gold", 5, edge=False
        )
        a.orb(128 + side * 49, 171, 15, "ice")
        a.line(f"M{128 + side * 9} 107l{side * 19} -42", INK, 9)
        a.part(oval(128 + side * 28, 64, 10), "night", 2)
    a.part(oval(128, 141, 16, 52), "night", 6)
    a.part(oval(128, 105, 22), "grape", 6)


@icon("Canopy", 10)
def parachute(a):
    for x in (32, 93, 163, 224):
        d = f"M{x} 110L{114 if x < 128 else 142} 202"
        a.line(d, INK, 14)
        a.line(d, "#d8edff", 6)
    a.part(
        "M22 119C20 -4 231 -4 234 119Q197 94 164 119Q128 95 92 119Q56 94 22 119Z",
        "rose",
        9,
    )
    a.part("M89 117Q90 51 128 27Q166 47 167 117Q125 95 89 117Z", "gold", 8, edge=False)
    a.part(box(93, 173, 70, 47, 9), "honey", 8)
    a.part(box(119, 173, 18, 47, 1), "gold", 7, edge=False)


@icon("Rewards", -7)
def crown(a):
    back = "M35 126L60 59Q63 50 72 57L126 93L177 55Q185 50 189 60L218 126Z"
    a.part(back, "honey", 0, lip=0)
    d = "M24 86Q21 72 34 79L85 111L121 36Q128 21 136 36L172 112L221 78Q235 70 231 86L209 187Q207 199 196 201Q126 219 58 201Q48 198 46 185Z"
    a.part(d, "gold", 0, lip=0)
    a.paint("M25 80L85 111L79 137L44 120Z", a.tone("gold", 0))
    a.paint(
        "M128 29Q132 30 136 36L172 112L221 78Q235 70 231 86L209 187Q207 199 196 201L182 204L199 125L163 139L128 112Z",
        a.tone("gold", 2),
    )
    a.paint("M129 32L128 116L85 130Z", "#ffdf45")
    a.paint("M41 156Q128 184 216 156L211 183Q128 212 46 183Z", a.tone("honey", 1))
    a.paint("M41 153Q128 179 216 153L212 175Q128 202 45 175Z", a.tone("gold", 0))
    rim = rounded([(128, 99), (168, 143), (128, 187), (87, 143)], 7)
    a.part(rim, "honey", 0, edge=False, lip=4)
    gem = rounded([(128, 109), (157, 143), (128, 175), (98, 143)], 5)
    a.paint(gem, "rose")
    a.paint("M100 143L128 136L156 143L128 174Z", a.tone("rose", 2))
    a.paint("M100 143L128 111V136Z", a.tone("rose", 0))
    a.paint("M28 81L73 108L38 93L37 124Z", "#fff")


@icon("Rewards", 5)
def trophy(a):
    for x in (25, 138):
        a.part(box(x, 60, 93, 83, 38), "honey", 0)
        a.paint(box(x + 18, 79, 58, 44, 20), INK)
    a.part(
        "M112 133H145Q141 173 178 187L180 207Q131 226 76 207L78 187Q113 173 112 133Z",
        "honey",
        0,
    )
    a.part("M57 59Q61 163 128 163Q197 161 199 59Z", "gold", 0, edge=True, lip=7)
    a.part(oval(128, 60, 73, 33), "gold", 3, edge=True, lip=2)
    a.paint(oval(128, 58, 56, 20), "wood")
    a.paint("M75 63Q123 39 181 64Q134 92 75 63Z", "honey")
    a.part(
        "M78 189Q128 179 178 189L180 207Q128 223 76 207Z", "gold", 0, edge=False, lip=2
    )
    a.paint("M63 78L97 91L74 88L76 116Z", "#fff")


@icon("Rewards", -6)
def chest(a):
    side = "M24 87C24 35 80 40 80 103L80 215Q77 215 70 211L34 191Q24 185 24 173Z"
    shell = "M24 87C24 64 33 50 49 48L191 31C212 28 230 48 230 81V176Q230 193 213 196L90 215Q80 217 70 211L34 191Q24 185 24 173Z"
    face = "M80 103C80 64 63 47 49 48L191 31C212 28 230 48 230 81V176Q230 193 213 196L90 215Q84 216 80 215Z"
    a.part(shell, "wood", depth=0, lip=0)
    a.paint(side, a.tone("wood", 2))
    a.paint("M24 87C24 35 80 40 80 103V132L24 105Z", "wood")
    a.paint("M24 161L80 191V215L34 191Q24 185 24 173Z", a.tone("wood", 3))
    a.paint(face, a.tone("honey", 2))
    a.paint(
        "M80 103C80 64 63 47 49 48L191 31C212 28 230 48 230 81V108L80 131Z", "honey"
    )
    a.paint("M49 48L191 31Q214 29 224 51L75 71Q65 48 49 48Z", a.tone("honey", 0))
    a.paint(
        "M80 183L230 160V176Q230 193 213 196L90 215Q84 216 80 215Z", a.tone("honey", 3)
    )
    a.paint("M24 142L80 171L230 148V152L80 175L24 146Z", "cocoa", 0.42)

    # The brass wraps over the crown and widens into the bottom corners.
    a.paint(
        "M24 87C24 64 33 50 49 48C65 46 80 66 80 103V215L62 206V97C62 56 37 54 37 88V193L34 191Q24 185 24 173Z",
        a.tone("gold", 2),
    )
    a.paint(
        "M49 48L73 45C92 43 104 66 104 99V209L90 215Q84 216 80 215V103C80 64 63 47 49 48Z",
        "gold",
    )
    a.paint(
        "M165 34L191 31C212 28 230 48 230 81V176Q230 193 213 196L206 197V85C206 52 188 31 165 34Z",
        "gold",
    )
    a.paint("M49 48L73 45C88 43 99 59 102 77L78 80Q70 48 49 48Z", "#ffe75c")
    a.paint("M165 34L191 31Q218 28 226 60L203 64Q193 33 165 34Z", "#ffe75c")
    a.paint(
        "M80 192L230 169V176Q230 193 213 196L90 215Q84 216 80 215Z", a.tone("gold", 2)
    )
    a.paint("M80 192L230 169V181L80 204Z", "gold")
    a.paint("M24 100L80 126L230 103V123L80 146L24 118Z", "cocoa")
    a.paint("M24 94L80 120L230 97V115L80 138L24 111Z", a.tone("gold", 2))
    a.paint("M80 120L230 97V115L80 138Z", "gold")
    a.paint("M80 120L230 97V102L80 125Z", "#ffe75c")

    # Recessed keyhole on a shield-shaped clasp.
    plate = "M132 104L176 97Q186 96 186 107V136Q186 151 159 163Q154 165 148 163Q124 157 124 145V115Q124 106 132 104Z"
    a.paint(
        "M120 122L190 111V140Q190 158 159 171Q151 174 144 170Q120 163 120 149Z",
        "cocoa",
        0.59,
    )
    a.part(plate, "gold", depth=7, edge=False, lip=3)
    a.paint(
        "M124 119V115Q124 106 132 104L176 97Q186 96 186 107V109Q183 104 176 105L133 111Q126 112 124 119Z",
        "#fff191",
    )
    a.paint(oval(154, 122, 11), "#512039")
    a.paint(
        "M150 124L158 123L165 142Q166 145 162 145L146 148Q142 149 143 145Z", "#512039"
    )
    a.paint(
        "M61 110L80 119L113 115L85 125Q81 127 81 131L79 155L76 130Q76 124 71 120Z",
        "#fff",
    )


@icon("Rewards", -12)
def ticket(a):
    a.part(
        "M26 65H230V103C196 103 196 149 230 149V188H26V149C60 149 60 103 26 103Z",
        "grape",
        10,
    )
    a.part("M26 65H78V188H26V149C60 149 60 103 26 103Z", "gum", 9, edge=False)
    for y in range(72, 177, 24):
        a.line(f"M82 {y}v9", "#542287", 6)
    badge(a, 140, 123, 48)
    a.paint("M29 68H64L35 74L30 97Z", "#fff")


@icon("Rewards", -8)
def cash(a):
    a.part(
        rounded([(23, 83), (124, 29), (233, 76), (232, 166), (141, 222), (23, 169)], 9),
        "pine",
        0,
        edge=True,
        lip=0,
    )
    a.part("M140 130L232 76V162Q232 167 225 171L141 221Z", "pine", 0, edge=False, lip=0)
    a.paint("M140 130L232 76V162Q232 167 225 171L141 221Z", a.tone("pine", 2), 0.54)
    a.part(
        rounded([(23, 83), (124, 26), (233, 76), (140, 135)], 9),
        "leaf",
        0,
        edge=False,
        lip=0,
    )
    a.paint("M47 83L124 40L208 77L139 120Z", "pine")
    a.paint(oval(128, 80, 38, 19), a.tone("pine", 0))
    a.part("M67 59L103 39L209 88L176 110Z", "gold", 0, edge=False, lip=0)
    a.part("M176 110L209 88L209 182L176 201Z", "honey", 0, edge=False, lip=0)
    a.paint("M144 96L176 110L198 95L180 113L176 144L173 114Z", "#fff")


@icon("Boosts", 9)
def bolt(a):
    d = rounded(
        [(120, 23), (207, 23), (153, 99), (219, 99), (70, 230), (104, 145), (39, 145)],
        10,
    )
    a.part(d, "gold", 0, edge=True, lip=6)
    a.paint("M122 28L204 24L151 100L112 118Z", a.tone("gold", 0), 0.64)
    a.paint("M78 221L133 126L206 105Z", a.tone("honey", 1), 0.78)
    a.paint("M93 67L119 28L156 25L124 33Z", "#fff")


@icon("Boosts", 19)
def magnet(a):
    a.part(
        "M40 58H98V134A30 30 0 0 0 158 134V58H216V134A88 88 0 0 1 40 134Z", "rose", 9
    )
    for x in (39, 157):
        a.part(box(x, 38, 60, 59, 6), "snow", 8)
    a.paint("M43 41H81L50 47L44 78Z", "#fff")


@icon("Boosts", -8)
def wing(a):
    a.part(
        "M29 175Q26 96 109 83Q168 76 227 40Q237 99 184 120L213 116Q212 161 158 170L178 178Q151 224 79 199Z",
        "steel",
        9,
    )
    a.part(
        "M32 164Q35 101 108 83Q168 76 227 40Q222 101 161 115L209 108Q191 150 122 156L166 166Q122 199 64 177Z",
        "snow",
        8,
    )
    a.paint("M68 145Q111 111 179 95Q95 132 68 163Z", "ice")
    a.part(oval(66, 166, 43), "gold", 8)
    a.orb(66, 166, 25, "ice")
    a.paint("M43 158Q45 138 63 140Q51 144 43 158Z", "#fff")


@icon("Boosts", 7)
def flame(a):
    a.part(
        "M125 222C51 220 25 152 56 96Q77 123 84 117C80 73 104 37 144 21Q138 77 173 96Q188 92 191 64C245 137 209 222 125 222Z",
        "rose",
        1,
        edge=True,
        lip=7,
    )
    a.part(
        "M124 215Q67 206 81 141Q93 154 105 153Q98 111 131 83Q137 128 165 138L180 119Q203 211 124 215Z",
        "honey",
        0,
        edge=False,
        lip=4,
    )
    a.part(
        "M128 214Q95 204 112 169L123 181L139 147Q172 205 128 214Z",
        "gold",
        0,
        edge=False,
        lip=2,
    )


@icon("Boosts", -7)
def heart(a):
    a.part(
        "M118 211C70 177 25 138 28 86C30 35 91 18 128 64C168 19 229 34 229 92C229 138 181 183 137 213Q128 220 118 211Z",
        "rose",
        2,
        edge=True,
        lip=7,
    )
    a.part(
        rounded(
            [
                (108, 83),
                (148, 83),
                (148, 111),
                (178, 111),
                (178, 149),
                (148, 149),
                (148, 178),
                (108, 178),
                (108, 149),
                (78, 149),
                (78, 111),
                (108, 111),
            ],
            7,
        ),
        "snow",
        0,
        edge=False,
        lip=2,
    )
    a.paint("M48 85Q49 58 83 55Q71 71 48 85Z", "#fff")


@icon("Boosts", 38)
def rocket(a):
    a.part("M107 162Q70 181 126 230Q180 187 148 162Z", "honey", 5)
    a.paint("M114 166Q101 185 128 211Q154 180 143 166Z", "gold")
    a.part("M101 95Q45 109 49 196L103 158H153L207 196Q210 109 155 95Z", "rose", 8)
    a.part(box(87, 139, 82, 36, 11), "night", 8)
    a.part("M128 20Q190 55 171 147H85Q66 55 128 20Z", "snow", 9)
    a.part("M128 20Q153 35 166 68Q128 60 90 68Q104 34 128 20Z", "rose", 6, edge=False)
    a.paint("M101 60Q110 40 127 26L112 52Z", "#fff")
    a.part(oval(128, 104, 29), "steel", 5, edge=False)
    a.orb(128, 103, 21, "blue")


@icon("Boosts", -12)
def luck(a):
    a.part("M110 135Q131 185 100 217L122 229Q160 177 137 127Z", "pine", 5)
    for i, (x, y) in enumerate([(76, 71), (174, 71), (176, 164), (75, 164)]):
        a.part(oval(x, y, 49, 48), "leaf" if i in (0, 1) else "pine", 9)
        a.paint(poly([(128, 118), (x - 12, y), (x, y - 8)]), "#fcff99", 0.36)
    a.orb(127, 118, 22, "gold")


@icon("Market", -6)
def banana(a):
    a.part(
        "M39 153C133 193 174 88 145 61L136 35L162 25L174 58C253 132 164 248 58 203L26 175Z",
        "gold",
        9,
    )

    a.paint("M136 35L162 25L168 41L144 51ZM39 153L48 166L37 184L26 175Z", "wood")
    a.paint("M43 173Q144 217 180 105Q168 202 65 198Z", a.tone("honey", 0))
    a.paint("M51 167Q87 174 107 162Q77 183 51 167Z", "#ffef89")


@icon("Market", -6)
def apple(a):
    # An offset stem and cupped leaf above two uneven lobes.
    a.part(
        "M115 94Q122 63 99 43Q90 33 103 26Q117 17 125 27Q146 52 136 87Z",
        "wood",
        0,
        lip=4,
    )
    a.paint("M99 43Q92 34 103 26Q117 18 125 27Q129 35 99 43Z", a.tone("wood", 0))
    leaf = "M133 77Q146 14 218 33Q210 94 133 77Z"
    a.part(leaf, "leaf", 0, lip=4)
    a.paint("M133 77Q160 53 200 43Q163 61 148 79Z", "pine", 0.63)
    fruit = "M123 85C75 48 25 75 26 131C27 180 74 242 115 225Q128 219 141 224C188 241 231 180 230 126C230 76 191 49 146 78Q132 89 123 85Z"
    a.part(fruit, "rose", 0, lip=0)
    a.paint(
        "M26 131Q27 86 66 72C29 107 53 180 88 201C148 211 215 153 218 87C251 132 205 245 141 224Q128 219 115 225C74 242 27 180 26 131Z",
        a.tone("rose", 2),
    )
    a.paint("M124 86Q87 63 58 95Q39 119 55 154C49 114 71 82 124 86Z", a.tone("rose", 0))
    a.paint("M104 76Q128 87 151 75Q133 100 104 76Z", a.tone("rose", 3), 0.64)
    a.paint("M62 125C62 103 94 86 100 99C106 114 65 147 62 125Z", "#fff")


@icon("Market", -5)
def pineapple(a):
    a.part(
        "M78 98Q45 75 40 39Q72 40 100 63Q106 33 121 18Q143 30 151 61Q184 34 214 29Q209 71 181 99Z",
        "pine",
        8,
    )
    a.part("M59 65L107 82L132 46L149 79L204 57L167 118H96Z", "leaf", 6)
    a.part(box(54, 86, 148, 139, 63), "gold", 7)
    for x, y in [(108, 128), (148, 128), (91, 169), (128, 169), (165, 169)]:
        a.line(f"M{x - 9} {y - 4}l10 9 10 -9", "#e9791c", 7, 0.73)


@icon("Market", 9)
def berry(a):
    a.part("M128 220C35 178 -1 62 103 64H153C257 62 221 178 128 220Z", "rose", 8)
    for x, y in [(82, 129), (128, 130), (174, 129), (107, 165), (149, 165)]:
        a.paint(oval(x, y, 5, 8), "gold")
    a.part(
        "M109 70L102 35Q102 21 132 25L142 66Q162 42 195 37L177 69Q206 70 218 94L158 92Q152 113 134 118L105 91Q70 110 43 103Q61 76 81 66L63 39Q90 41 109 70Z",
        "leaf",
        9,
    )


@icon("Market", -5)
def basket(a):
    a.part(
        "M84 121Q76 49 137 47Q190 47 198 111L174 118Q161 41 112 81L102 117Z", "steel", 0
    )
    a.part(
        rounded([(26, 99), (153, 73), (229, 99), (108, 136)], 8),
        "rose",
        0,
        edge=True,
        lip=0,
    )
    a.paint("M45 101L150 82L208 100L111 124Z", "cocoa")
    a.part(
        rounded(
            [(30, 100), (110, 129), (228, 99), (211, 190), (107, 219), (46, 191)], 11
        ),
        "rose",
        0,
        edge=True,
        lip=3,
    )
    a.part(
        "M109 130L227 100L211 184Q210 191 201 193L107 218Z",
        "rose",
        0,
        edge=False,
        lip=0,
    )
    a.paint("M30 102L109 130L107 218L52 193Q47 191 45 185Z", a.tone("rose", 3), 0.52)
    a.part(
        "M22 102Q22 94 31 98L108 124L223 94Q235 93 232 107L229 120L109 151L27 123Z",
        "gum",
        0,
        edge=True,
        lip=2,
    )
    a.part(
        "M49 117L50 67Q50 51 63 48L153 27Q167 24 167 41V86L150 90V49L70 68V121Z",
        "steel",
        0,
    )
    for x in [132, 159, 186]:
        a.line(f"M{x} {160 - (x - 132) * 0.26}l-3 27", a.tone("rose", 3), 10)
    a.paint("M83 116L108 124L135 117L113 129L108 154L105 130Z", "#fff")


@icon("Market", 5)
def stall(a):
    a.part(box(47, 64, 162, 147, 13), "gold", 9)
    a.part(box(73, 107, 110, 104, 10), "night", 7, edge=False)
    a.part(box(34, 180, 188, 33, 8), "honey", 8)
    for j in range(5):
        x = 28 + 40 * j
        t = 55 + 29 * j
        a.part(
            f"M{t} 40h29L{x + 40} 98q0 42 -40 0Z", "rose" if j % 2 == 0 else "snow", 8
        )
    for x, y, k in [(97, 164, "rose"), (155, 161, "leaf"), (126, 152, "gold")]:
        a.orb(x, y, 18, k)


@icon("Market", -3)
def box_crate(a):
    a.part(
        rounded(
            [(26, 77), (143, 36), (230, 76), (230, 186), (111, 227), (26, 184)], 11
        ),
        "wood",
        0,
        edge=True,
        lip=0,
    )
    a.part(
        "M110 116L230 76V177Q230 186 222 189L110 227Z", "honey", 0, edge=False, lip=4
    )
    a.part(
        rounded([(26, 77), (143, 36), (230, 76), (110, 119)], 10),
        "gold",
        0,
        edge=False,
        lip=0,
    )
    a.paint("M124 130L212 99V172L124 202Z", "wood")
    a.part(
        "M118 189L201 101L217 99V113L133 204L118 209Z", "honey", 0, edge=False, lip=2
    )
    a.paint("M39 104L93 131V194L39 168Z", "cocoa", 0.48)
    a.paint("M55 65L140 103L165 95L82 56Z", "honey")
    a.paint("M87 106L110 116L144 105L115 122L110 161L106 121Z", "#fff")


@icon("Market", -6)
def monkey(a):
    for x in (62, 194):
        a.part(oval(x, 130, 39), "wood", 8)
        a.paint(oval(x, 130, 25), "cream")
    a.part(
        "M47 122Q47 60 100 51Q104 43 88 28Q113 26 139 46Q145 40 162 29L159 54Q213 64 209 132Q211 208 128 211Q46 211 47 122Z",
        "wood",
        10,
    )
    a.part(
        "M128 93C89 50 42 110 76 146C49 215 207 215 180 146C214 110 167 50 128 93Z",
        "cream",
        6,
        edge=False,
    )
    for x in (97, 159):
        eye(a, x, 123, 12)
    for x in (82, 174):
        a.paint(oval(x, 148, 11, 6), "rose", 0.48)
    a.paint(oval(128, 147, 12, 7), "cocoa")
    a.line("M105 164Q128 183 151 164", INK, 6)


@icon("Menus", -5)
def home(a):
    a.part(
        rounded(
            [(38, 102), (127, 67), (210, 103), (210, 192), (91, 222), (38, 189)], 11
        ),
        "honey",
        0,
        edge=True,
        lip=0,
    )
    a.part(
        "M89 119L148 54L210 99V183Q210 192 201 194L91 222Z",
        "gold",
        0,
        edge=False,
        lip=3,
    )
    a.part(box(59, 41, 37, 57, 8), "wood", 1)
    a.part(
        rounded(
            [
                (17, 110),
                (82, 49),
                (156, 32),
                (230, 93),
                (216, 116),
                (153, 71),
                (94, 145),
                (21, 131),
            ],
            10,
        ),
        "rose",
        0,
        edge=True,
        lip=3,
    )
    a.paint("M20 124L90 135L154 36L89 118L19 106Z", a.tone("rose", 3), 0.46)
    a.part(
        "M128 212V154Q128 124 154 123Q179 121 179 143V200Z",
        "wood",
        0,
        edge=False,
        lip=3,
    )
    a.orb(164, 169, 7, "gold")
    a.paint("M67 53L85 49L108 43L83 57L61 79L74 58Z", "#fff")


@icon("Menus", 9)
def settings(a):
    pts = []
    for i in range(8):
        for deg, r in [(-18, 82), (-11, 103), (11, 103), (18, 82)]:
            rad = (i * 45 + deg) * pi / 180
            pts.append((133 + r * cos(rad) * 0.94, 126 + r * sin(rad)))
    a.part(
        rounded([(x - 14, y + 3) for (x, y) in pts], 8), "steel", 0, edge=True, lip=5
    )
    a.part(rounded(pts, 8), "steel", 0, edge=True, lip=0)
    a.paint(rounded(pts, 8), a.tone("steel", 0), 0.36)
    a.paint(oval(133, 126, 47, 50), INK)
    a.part(oval(141, 122, 39, 44), "steel", 0, edge=False, lip=4)
    a.paint("M107 121Q110 89 139 84L120 96Z", "#fff")


@icon("Menus", 6)
def journal(a):
    a.part(
        rounded(
            [(26, 84), (137, 31), (224, 115), (224, 167), (118, 226), (26, 155)], 11
        ),
        "mint",
        0,
        edge=True,
        lip=2,
    )
    a.part("M113 161L218 116Q204 138 220 160L113 216Z", "cream", 0, edge=False, lip=3)
    a.part(
        rounded([(26, 86), (139, 26), (230, 106), (116, 173)], 12),
        "mint",
        0,
        edge=True,
        lip=0,
    )
    a.paint("M38 96L52 108L162 46L149 35Z", a.tone("mint", 2), 0.62)
    a.paint(
        "M103 128Q77 111 103 96Q115 90 141 92Q170 95 156 108Q143 115 137 124Q127 135 103 128Z",
        "cream",
    )
    for x, y, r in [(78, 98, 10), (94, 81, 11), (119, 71, 11), (145, 75, 10)]:
        a.paint(oval(x, y, r, r * 0.8), "cream")
    a.paint("M63 65L33 87L36 115L39 89L57 81L42 83Z", "#fff")


@icon("Menus", 8)
def mail(a):
    a.part(box(25, 56, 206, 143, 15), "ice", 9)
    a.paint("M29 188L111 108H145L227 188L139 137H112Z", "#2954c1", 0.46)
    a.part("M28 72Q28 55 45 55H211Q228 55 228 72L139 143Q128 151 117 143Z", "snow", 10)
    a.part(oval(128, 137, 34), "rose", 6, edge=False)
    badge(a, 128, 135, 21, "gold")
    a.paint("M33 64L72 59L42 68L58 93Z", "#fff")


@icon("Menus", -5)
def friends(a):
    a.part("M118 175Q124 103 171 108Q230 108 230 175Q177 200 118 175Z", "grape", 8)
    a.part(oval(173, 80, 43), "gum", 8)
    a.part("M23 197Q23 123 93 123Q160 123 162 197Q97 224 23 197Z", "blue", 9)
    a.part(oval(92, 91, 52), "ice", 9)
    a.paint("M55 79Q63 54 90 54Q63 71 63 78Q54 89 55 79Z", "#fff")


@icon("Menus", 6)
def quests(a):
    a.part(box(45, 38, 166, 181, 13), "wood", 9)
    a.part(box(60, 55, 136, 146, 9), "snow", 6, edge=False)
    a.part(box(89, 26, 78, 49, 13), "steel", 7)
    a.paint(oval(128, 45, 8), "night")
    a.paint("M93 31L117 30L98 35L94 54Z", "#fff")
    for y in (105, 140, 175):
        a.line(f"M79 {y}l9 8 15 -18", "#22bd77", 10)
        a.line(f"M121 {y}h54", "#7894cd", 9)


@icon("Menus", -5)
def lock(a):
    a.part(
        "M51 111L51 83C51 12 182 -6 186 72V108L152 110V77C151 36 84 45 84 85V110Z",
        "steel",
        0,
        edge=True,
        lip=3,
    )
    a.part(
        "M29 118Q29 102 44 99L175 77Q200 73 213 86Q223 93 223 112V179Q223 195 207 200L87 226Q65 230 52 217L36 204Q29 198 29 179Z",
        "honey",
        0,
        edge=True,
        lip=0,
    )
    a.part(
        "M65 128Q65 111 82 108L206 86Q223 86 223 104V181Q223 197 205 201L87 226Q65 231 65 211Z",
        "gold",
        0,
        edge=False,
        lip=4,
    )
    a.paint(
        "M35 106L67 119L215 90Q200 71 171 77L48 98Q38 99 35 106Z", a.tone("gold", 0)
    )
    a.paint("M128 166Q107 146 130 129C154 111 176 141 151 162L163 188L117 196Z", "wood")
    a.paint("M119 144Q130 114 155 130Q131 123 129 160Z", "cocoa", 0.7)
    a.paint("M43 109L67 115L99 111L71 122L66 162L62 123Z", "#fff")


@icon("Winter", 7)
def snowman(a):
    a.part(oval(128, 165, 80, 62), "snow", 7)
    a.part("M74 124L111 138L87 201L55 187Z", "rose", 5)
    a.part(box(58, 119, 140, 35, 14), "rose", 7)
    a.part(oval(128, 92, 63, 49), "snow", 5)
    a.part(box(70, 29, 116, 60, 29), "blue", 7)
    a.part(oval(183, 38, 23), "snow", 4)
    a.part(box(56, 63, 144, 29, 14), "ice", 6)
    for x in (101, 153):
        eye(a, x, 110, 7)
    for y in (175, 201):
        a.orb(129, y, 7, "night")
    a.part("M124 111L171 122L124 130Z", "honey", 4, edge=False)


@icon("Winter", -11)
def mitten(a):
    a.part(
        "M84 187L34 114Q24 80 54 78Q70 76 85 103V72Q89 19 144 24Q207 24 204 96L190 184Z",
        "rose",
        8,
    )
    a.part(box(72, 165, 134, 51, 18), "snow", 9)
    for x in [95, 122, 149, 176]:
        a.line(f"M{x} 179v23", "#a7c7ed", 6, 0.75)
    badge(a, 145, 102, 41)


@icon("Winter", 10)
def ornament(a):
    a.part(oval(128, 45, 23, 24), "gold", 5)
    a.paint(oval(128, 45, 11, 13), "wood")
    a.part(box(97, 47, 62, 45, 6), "gold", 7)
    a.part(oval(128, 143, 81), "grape", 8)
    a.part("M50 123Q128 147 206 123V161Q128 187 50 161Z", "gum", 5, edge=False)
    a.paint("M64 116Q75 83 107 78Q81 99 74 113Q68 122 64 116Z", "#fff")
    for x, y in [(79, 149), (177, 149)]:
        a.orb(x, y, 10, "gold")
    badge(a, 128, 147, 39)


@icon("Winter", -7)
def cocoa(a):
    a.part(box(138, 88, 91, 96, 39), "rose", 9)
    a.paint(box(161, 111, 47, 48, 23), "night")
    a.part("M35 79H185V156Q185 219 119 219H101Q35 219 35 156Z", "rose", 8)
    a.part(oval(110, 80, 76, 29), "snow", 6)
    a.paint(oval(110, 81, 65, 19), "cocoa")
    a.part("M76 79Q45 68 78 49Q91 45 93 29Q119 45 138 47Q179 65 145 79Z", "cream", 5)
    a.orb(103, 40, 15, "rose")
    a.paint("M40 91L65 104L49 100L43 134Z", "#fff")
    badge(a, 111, 157, 37, "snow")


@icon("Winter", 5)
def stocking(a):
    a.part("M96 53H208V175Q209 220 144 220H69Q26 218 27 177Q28 137 96 132Z", "rose", 8)
    a.part("M152 217Q158 159 207 157V178Q205 212 152 217Z", "mint", 6, edge=False)
    a.part("M72 137Q105 169 72 219Q27 218 27 178Q26 145 72 137Z", "snow", 6, edge=False)
    a.part(box(79, 29, 143, 56, 16), "snow", 9)
    badge(a, 149, 126, 33, "gold")


@icon("Winter", 12)
def bell(a):
    a.part(oval(128, 44, 24), "rose", 7)
    a.part(oval(128, 197, 29), "honey", 7)
    a.part(
        "M43 174Q68 148 65 109Q67 52 128 49Q189 52 191 109Q188 148 213 174Z", "gold", 9
    )
    a.part(box(33, 161, 190, 37, 17), "gold", 8)
    a.paint("M73 106Q79 72 110 60Q94 70 83 99Q74 113 73 106Z", "#fff")


@icon("Winter", -7)
def snowflake(a):
    for i in range(6):
        t = i * pi / 3

        def axis(x, y, t=t):
            return (128 + cos(t) * x - sin(t) * y, 124 + sin(t) * x + cos(t) * y)

        pts = [
            (-12, 0),
            (-12, -47),
            (-45, -69),
            (-32, -84),
            (-12, -70),
            (-12, -100),
            (12, -100),
            (12, -70),
            (32, -84),
            (45, -69),
            (12, -47),
            (12, 0),
        ]
        a.part(rounded([axis(*pt) for pt in pts], 5), "ice", 0, lip=0)
    a.part(star(128, 124, 50, 6, 0.72), "snow", 7, edge=False)
    a.orb(128, 123, 21, "blue")
