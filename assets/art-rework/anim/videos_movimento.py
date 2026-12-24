# Video (mp4) tambem dos movimentos: gen.py so faz video dos ataques e pula os ja aprovados.
import os
src = open(os.path.join(os.path.dirname(__file__), "gen.py"), encoding="utf-8").read()
a = 'if mode == "video" and oid not in ATTACKS:'
b = 'if mode != "check" and oid in APPROVED:'
assert a in src and b in src
src = src.replace(a, 'if oid in ATTACKS:').replace(b, 'if False:')
__file__ = os.path.join(os.path.dirname(__file__), "gen.py")
exec(compile(src, __file__, "exec"))
