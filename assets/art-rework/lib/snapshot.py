"""python lib/snapshot.py <rodada> <grupo: tornados|skins|objects|vfx|anim> — copia exports, scripts e previas (sem sobrescrever)."""
import os, sys, shutil
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rnd, group = sys.argv[1], sys.argv[2]
dst = os.path.join(root, "versions", f"r{rnd}")
for src, to in ((group, group), (os.path.join("previews", group), os.path.join("previews", group))):
    s = os.path.join(root, src)
    if os.path.isdir(s):
        assert not os.path.exists(os.path.join(dst, to)), "rodada ja salva: " + to
        shutil.copytree(s, os.path.join(dst, to), ignore=shutil.ignore_patterns("__pycache__", "*.blend1"))
print("ok", dst, group)
