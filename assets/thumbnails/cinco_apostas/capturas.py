"""Fotografa o simulador offline (Edge sem janela). uso: capturas.py Home.html pasta_temp nome:hash ..."""
import subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
HOOK = """<script>{const q=new URLSearchParams(location.hash.slice(1));if(q.has('f')){
if(q.get('p')==='1'){phone=true;const s=document.createElement('style');s.textContent='header,aside,#compact{display:none!important}main{display:block!important}';document.head.append(s)}
variant=q.get('v')==='all'?ALL:+q.get('v');version=+(q.get('c')||0);setFeed(+q.get('f'));if(q.has('m')){mode=+q.get('m');draw()}if(q.has('pos')){pos=+q.get('pos');draw()}
if(q.get('g')==='1')document.documentElement.style.filter='grayscale(1)'}}</script>"""
def main(html, tmp, jobs):
    tmp = Path(tmp); tmp.mkdir(parents=True, exist_ok=True)
    pag = tmp / "sim.html"; pag.write_text(Path(html).read_text(encoding="utf-8") + HOOK, encoding="utf-8")
    def um(j):
        nome, h, tam = j.split("|")
        with tempfile.TemporaryDirectory(dir=tmp, ignore_cleanup_errors=True) as perfil:
            subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--no-first-run", f"--user-data-dir={perfil}", "--hide-scrollbars",
                            "--force-device-scale-factor=2", f"--window-size={tam}", "--virtual-time-budget=3000",
                            f"--screenshot={(tmp / (nome + '.png')).resolve()}", pag.resolve().as_uri() + "#" + h],
                           check=True, capture_output=True, timeout=50)
    with ThreadPoolExecutor(4) as ex: list(ex.map(um, jobs))
if __name__ == "__main__": main(sys.argv[1], sys.argv[2], sys.argv[3:])
