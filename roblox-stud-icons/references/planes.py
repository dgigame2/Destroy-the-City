"""Three planes of a floating fruit shipment. All three faces share one grid."""

from ink import oval


def sky_crate(a):
    a.part("M29 78L128 120L128 225L29 180Z", "blue", 0, lip=0)
    a.part("M128 120L227 78V180L128 225Z", "grape", 0, lip=0)
    a.part("M29 78L128 35L227 78L128 121Z", "ice", 0, lip=0)
    a.paint("M29 78L128 35L74 65L101 83L61 72Z", "#fff", 0.86)
    a.paint("M128 121L227 78L227 92L128 135Z", "#4318a7", 0.3)
    a.paint("M149 110L190 92V136L170 132L149 152Z", "honey")
    a.paint("M149 110L50 67L90 50L190 92Z", "gold")
    a.paint("M29 158L128 200V225L29 180Z", "#343ac3", 0.45)
    a.part(
        "M86 129Q53 105 51 135Q52 158 80 177Q102 180 109 156Q114 125 86 129Z",
        "rose",
        5,
        edge=False,
        lip=3,
    )
    a.part("M83 132Q81 102 111 109Q104 134 83 132Z", "leaf", 4, edge=False, lip=2)
    a.paint(oval(66, 137, 5, 7), "#fff")


ICONS = {"sky-crate": ("Freight", -6, sky_crate)}
