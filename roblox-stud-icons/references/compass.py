"""Trail compass, a custom collection for roblox-stud-icons."""

from ink import oval, poly


def compass(a):
    a.part(oval(128, 42, 27), "gold", 6)
    a.paint(oval(128, 41, 13), "night")
    a.part(oval(128, 136, 98), "gold", 9)
    a.paint("M44 114Q53 73 97 54Q68 73 58 96Q50 114 44 114Z", "#fff")
    a.part(oval(128, 136, 79), "night", 3, edge=False)
    a.part(oval(128, 137, 73), "blue", 2, edge=False)
    for path in [
        "M119 66H137L128 83Z",
        "M119 208H137L128 191Z",
        "M58 128V146L75 137Z",
        "M198 128V146L181 137Z",
    ]:
        a.paint(path, "snow")
    a.paint(poly([(167, 87), (158, 159), (89, 201), (98, 129)]), "night", 0.6)
    a.part(poly([(167, 80), (158, 157), (89, 194), (98, 117)]), "snow", 3, edge=False)
    a.paint("M167 80L158 157L98 117Z", "rose")
    a.paint("M98 117L167 80L128 137Z", "#fff", 0.28)
    a.paint("M158 157L89 194L128 137Z", "steel", 0.74)
    a.orb(128, 137, 14, "gold")


ICONS = {"compass": ("Travel", -10, compass)}
