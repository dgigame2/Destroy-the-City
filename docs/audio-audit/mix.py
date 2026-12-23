"""Nivel efetivo de cada uso: dB(A) do asset (com tom e EQ) + volume do Config.
Uso: python mix.py  (tabela antes -> depois, lendo os Configs atuais contra before.json)."""
import math, sys, numpy as np
from audit import load, metrics
XO = (400, 4000)  # crossovers padrao do EqualizerSoundEffect

def eq_metrics(d, pitch, eq):
    if any(eq):
        f = d["freq"] * pitch
        gain = np.where(f < XO[0], eq[0], np.where(f < XO[1], eq[1], eq[2]))
        db = np.where(d["db"] > -95, d["db"] + gain, d["db"])
        ratio = (10 ** (db / 10)).sum(1) / np.maximum((10 ** (d["db"] / 10)).sum(1), 1e-12)
        d = dict(d, db=db, rms=d["rms"] * np.sqrt(ratio), peak=d["peak"] * np.sqrt(ratio))
    return metrics(d, pitch)

# nome: (asset, vol antigo, tom antigo, alvo dB(A), vol novo, tom novo, eq(low, mid, high))
USES = {
 "Rebirth": ('tierup', 0.8, 0.75, -20, 0.59, 0.75, (0, 0, 0)),
 "Kill": ('boom', 0.8, 1.1, -20, 0.84, 1.1, (0, 0, 0)),
 "FormChange": ('form_change', 0.7, 1, -22, 0.92, 1, (-8, 10, 6)),
 "Death": ('death_v2', 0.7, 1, -24, (0, 0, 0), 1.0, 1.3, (-6, 6, 4)),
 "BlackHoleBlast": ('boom', 0.8, 0.5, -21, 0.48, 0.65, (-4, 6, 0)),
 "MagmaErupt": ('boom', 0.75, 0.6, -21, 0.58, 0.7, (-4, 4, 0)),
 "Evolve": ('tierup', 0.6, 1, -22, 0.46, 1, (0, 0, 0)),
 "Purchase": ('tierup', 0.6, 1.15, -22, 0.46, 1.15, (0, 0, 0)),
 "Thunder": ('boom', 0.8, 1.35, -22, 0.63, 1.35, (0, 0, 0)),
 "SkillBurst": ('boom', 0.7, 0.8, -23, 0.46, 0.8, (-4, 4, 0)),
 "VortexSlam": ('vortex_slam', 0.7, 1, -23, 0.61, 1, (-4, 4, 0)),
 "CrateRare": ('crate_rare', 0.7, 1, -23, 0.7, 1, (0, -2, -7)),
 "Crash": ('boom', 0.55, 0.7, -25, 0.37, 0.7, (-4, 4, 0)),
 "Hurt": ('ouch', 0.35, 0.8, -27, 0.3, 0.8, (0, 0, -8)),
 "BurstHit": ('hit', 0.6, 1, -25, 0.55, 1, (0, 0, 0)),
 "Reward": ('bubble', 0.5, 0.9, -27, 0.57, 0.9, (0, 0, 0)),
 "PullRelease": ('pull_release', 0.55, 1, -25, 0.35, 1, (0, 0, -4)),
 "CrateReveal": ('crate_reveal', 0.5, 1, -26, 0.64, 1, (0, 0, -8)),
 "LevelUpSlam": ('boom', 0.35, 1.45, -27, 0.35, 1.45, (0, 0, 0)),
 "LevelUpRow": ('pop', 0.4, 1.15, -29, 0.47, 1.15, (0, 0, 0)),
 "PullTap": ('pull_tap', 0.35, 1, -30, 0.27, 1, (0, 0, 0)),
 "PullCharge": ('pull_charge', 0.4, 1, -29, 0.27, 1, (0, 0, 0)),
 "SkillCast": ('swoosh', 0.5, 0.65, -29, 1.0, 0.65, (0, 0, 0)),
 "Equip": ('ping', 0.35, 1.3, -30, 0.24, 1.3, (0, 0, 0)),
 "WindFx": ('ping', 0.25, 0.7, -31, 0.22, 0.7, (0, 0, 0)),
 "Denied": ('denied', 0.3, 1, -31, (0, 0, 0), 0.75, 0.9, (0, -4, -20)),
 "Smash": ('pop', 0.3, 0.9, -31, 0.38, 0.9, (0, 0, 0)),
 "CrateTick": ('crate_tick', 0.3, 1, -29, 0.17, 1, (0, 0, 0)),
 "Click": ('switch', 0.25, 1.1, -38, 0.41, 1.1, (0, 0, -6)),
 "Hover": ('switch', 0.07, 1.9, -48, 0.13, 1.4, (0, 0, -8)),
 "Open": ('swoosh', 0.3, 1.6, -37, 0.34, 1.6, (0, 0, 0)),
 "Close": ('swoosh', 0.22, 1, -39, 0.31, 1, (0, 0, 0)),
 "Xp": ('coin', 0.08, 1.2, -42, 0.11, 1.2, (0, 0, 0)),
 "OrbPop": ('bubble', 0.45, 1.5, -30, 0.49, 1.5, (0, 0, 0)),
 "OrbWhoosh": ('swoosh', 0.18, 1.6, -40, 0.24, 1.6, (0, 0, 0)),
}

if __name__ == "__main__":
    data = load()
    print("| uso | asset | volume | tom | EQ low/mid/high | dB(A) antes | dB(A) depois | alvo |")
    print("|---|---|---|---|---|---|---|---|")
    for k, (a, v, p, t, nv, np_, eq) in USES.items():
        old = metrics(data[a], p)["loud"] + 20 * math.log10(v)
        new = eq_metrics(data[a], np_, eq)["loud"] + 20 * math.log10(nv)
        e = "/".join(map(str, eq)) if any(eq) else "-"
        print(f"| {k} | {a} | {v:g} > {nv:g} | {p:g} > {np_:g} | {e} | {old:.1f} | {new:.1f} | {t} |")
