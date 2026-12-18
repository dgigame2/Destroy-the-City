"""Domed reward case. Reuse the shell and draw the hardware separately."""

from ink import oval

PITCH = 29
ANGLE = -6


def barrel_case(a):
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

    a.paint("M25 164L80 192V215L35 191Q25 185 25 176Z", "#ea721c")
    a.paint("M24 161L80 191V202L24 173Z", "#ffac23")
    a.paint("M104 137L206 122V128L104 144Z", "#872327", 0.68)
    a.paint("M104 142L110 141V187L104 188Z", "#b4441b", 0.48)
    a.paint("M205 128L199 129V173L205 172Z", "#b4441b", 0.48)
    a.paint("M104 143L205 128V131L104 146Z", "#ffab4b")
    a.paint("M104 177L206 161V164L104 180Z", "#ffac45")
    a.paint("M80 192L230 169V173L80 196Z", "#ffdf44")
    a.paint(
        "M49 48L191 31Q211 29 219 46Q205 33 190 35L67 50Q78 58 78 76Q71 54 49 48Z",
        "#fff9ac",
        0.52,
    )
    a.paint("M106 77L204 64V68L106 81Z", "#ffb73b")
    a.paint("M39 130L61 140V145L39 135Z", "#752125", 0.5)
    # One shared tile. Continue the rows over two strips on the barrel lid,
    # the flat front and the narrow end, under the hardware.
    a.cap = 0.88
    a.align_grid((80, 103), (230, 80), ANGLE, inset=-3)
    a.project(
        "M24 87C24 74 32 65 49 63Q75 64 80 103V215Q75 214 70 211L34 191Q24 185 24 173Z",
        (80, 103),
        (80, 215),
        (-28, -13),
        design_pitch=29,
    )
    a.project(
        "M80 103L230 80V176Q230 193 213 196L90 215Q84 216 80 215Z",
        (80, 103),
        (230, 80),
        (0, 29.6),
        design_pitch=29,
    )
    a.project(
        "M76 73L225 53Q230 66 230 80L80 103Q80 84 76 73Z",
        (76, 73),
        (225, 53),
        (4, 30),
        design_pitch=29,
    )
    a.project(
        "M49 48L191 31Q215 29 225 53L76 73Q68 50 49 48Z",
        (64, 46),
        (213, 28),
        (15, 25),
        design_pitch=29,
    )


def chest(a):
    barrel_case(a)
    # Recessed keyhole on a shield-shaped clasp.
    plate = "M132 104L176 97Q186 96 186 107V136Q186 151 159 163Q154 165 148 163Q124 157 124 145V115Q124 106 132 104Z"
    a.paint(
        "M120 122L190 111V140Q190 158 159 171Q151 174 144 170Q120 163 120 149Z",
        "cocoa",
        0.59,
    )
    a.part(plate, "gold", depth=9, edge=False, lip=3)
    a.paint("M124 114Q124 106 132 104L176 97Q185 95 186 105V123L125 133Z", "#ffd82a")
    a.paint(
        "M124 119V115Q124 106 132 104L176 97Q186 96 186 107V109Q183 104 176 105L133 111Q126 112 124 119Z",
        "#fff191",
    )
    a.paint(
        "M148 129C134 120 144 108 154 108C166 108 172 122 160 130L167 144Q168 147 164 147L145 150Q140 151 141 146Z",
        "#ee881a",
    )
    a.paint(oval(154, 122, 11), "#512039")
    a.paint(
        "M150 124L158 123L165 142Q166 145 162 145L146 148Q142 149 143 145Z", "#512039"
    )
    a.paint(
        "M61 110L80 119L113 115L85 125Q81 127 81 131L79 155L76 130Q76 124 71 120Z",
        "#fff",
    )


ICONS = {"chest": ("Rewards", ANGLE, chest)}
