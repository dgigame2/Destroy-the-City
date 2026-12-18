"""Copy to the project and replace the lantern with a new silhouette."""

from ink import box, oval, star


def lantern(a):
    a.part(oval(128, 55, 35), "night", 6)
    a.paint(oval(128, 55, 18), "steel")
    glass = box(62, 82, 132, 120, 20)
    a.part(glass, "gold", 9)
    a.paint("M63 91H193V110Q126 103 63 114Z", "honey")
    a.paint(star(128, 141, 35, 4, 0.42), "#fffbe2")
    a.part(box(47, 51, 162, 44, 16), "blue", 9)
    a.part(box(50, 179, 156, 37, 12), "blue", 9)
    a.paint("M51 74Q50 55 66 55H94L63 61Z", "#fff")


ICONS = {"lantern": ("Travel", -9, lantern)}
