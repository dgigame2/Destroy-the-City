# blender -b --factory-startup -P build.py -- <Id> <pasta de saída> [render]
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit, crates

getattr(crates, kit.CRATE)()
kit.finish()
