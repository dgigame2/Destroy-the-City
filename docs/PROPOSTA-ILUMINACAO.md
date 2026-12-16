# Proposta: iluminação global (NÃO aplicada, aguarda aprovação)

Base atual (`LightingConfig`, `AtmosphereConfig`, `MapConfig`): ClockTime 9.8, Brightness 2.3, Ambient 104/112/140,
Exposure -0.25, ColorCorrection (sat 0.36, contrast 0.2), Bloom (intensidade 0.35, **threshold 1.8**), SunRays 0.1,
Atmosphere (densidade 0.26). `HorizonClient` mexe só em Density/Haze e liga/desliga Bloom/SunRays por tier.

Do vídeo da TVA (frames 0:02, 0:04, 0:26): sol baixo e quente contra céu azul saturado, sombras longas, fundo da cena com
contraste forte entre luz quente e sombra fria, efeitos roxos brilhando sobre ambiente mais escuro.

## Mudanças sugeridas (cada uma independente, testar uma por vez)
1. **Bloom threshold 1.8 -> 1.1** (intensidade 0.35 -> 0.3). Hoje o bloom quase nunca acende; com 1.1 só as luzes e FX Neon brilham, não o concreto claro da praça.
2. **Sol mais baixo e quente**: ClockTime 9.8 -> 8.6 (sombras mais longas), ColorShift_Top 255,236,200 -> 255,226,180.
3. **Sombra mais fria**: Ambient 104/112/140 -> 92/104/148 (contraste quente x frio do vídeo).
4. **Praça central clara demais** (concreto quase branco) lava os FX: escurecer o piso 15-20% ou baixar `Brightness` 2.3 -> 2.1 mantendo Exposure.
5. **SunRays** só no tier High, intensidade 0.1 -> 0.14.
6. **Atmosphere** Haze 1.4 -> 1.8 só ao longe (profundidade nos prédios do fundo) e cor mais azul no horizonte.

## Riscos
- Tudo isso muda o visual de todo o jogo: precisa de aprovação, teste em Low (sem Bloom/SunRays) e no celular.
- `LightingService.applyBiome` sobrescreve por mapa; a mudança vai em `MapConfig` (GardenVillage), não só em `LightingConfig`.
- Brilho das skills depende do bloom: ao mudar o threshold, rever Neon das outras skills.
