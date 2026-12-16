## 16/12 — Black Hole (Void Storm) refeito: VFX + luz (sessão VFX)
(A nota de Contexto do vault não existe no caminho indicado; seção guardada aqui para colar lá.)
- **O que mudou**: `client/City/BlackHoleFx.luau` reescrito (núcleo Neon preto, halo e anel do horizonte virados p/ câmera, 2 discos de faixas inclinados igual p/ qualquer ângulo girando em velocidades diferentes, pedras e filamentos em espiral que aceleram ao chegar perto, raios, poça de luz e onda de choque no chão, luzes). Fases: formação 0,6 s · sucção · sobrecarga 1 s · implosão 0,5 s (flash). Novo `client/City/BlackHoleGrade.luau`: ColorCorrection + Bloom PRÓPRIOS criados só enquanto há buraco (peso por distância da câmera, vários buracos por 1-Π(1-w), some sozinho se parar de atualizar). Não toca no Lighting global.
- **Lógica pura** `shared/Logic/BlackHole.luau` (phase, energy, flash, spiral, cameraWeight, combine) + 5 testes novos. Números em `shared/Config/BlackHoleFxConfig.luau`.
- **Assets**: `assets/blackhole/make_textures.py` (Python/Pillow, NÃO Blender) gera 7 PNGs, já enviados ao Roblox (ids no Config).
- **Docs**: `docs/blackhole/{ref,antes,depois}`, `docs/PROPOSTA-ILUMINACAO.md` (não aplicada).
- **Testar**: Studio Play, `/lvl 18`, tecla Q; Quality Low/Medium/High.
- **Check**: `lune run check fix` -> "Pipeline completo: tudo OK", 1516 testes. Dano/cooldown/alcance intactos.
