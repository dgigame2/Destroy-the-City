--!strict
-- Visual da onda do Tidal Surge / Typhoon (client/City/TidalWaveFx). Só aparência: dano e trajeto em Config/SkillConfig.
-- Malha = onda v3 (assets/blender/build_wave_v3.py -> Wave_v3.glb, ~25 x 14 x 18 studs): largura em X, altura em Y,
-- túnel/frente em -Z (LookVector). Base em Y = 0.

return table.freeze({
	Mesh = "M_TidalWaveV3", -- MeshPart em ReplicatedStorage.Assets (assets/malhas.luau). Sem ela, o SkillFx usa o visual antigo (Look "Tide")
	Texture = "", -- PREENCHER: "rbxassetid://..." da Wave_v3_Palette.png (mesma constante TIDAL_WAVE_V3_PALETTE em assets/malhas.luau)
	SpanRadii = 2.4, -- largura da onda (X) = isto x o raio da zona; a altura e a profundidade acompanham (escala uniforme)
	StartScale = 0.2, -- nasce com esta fração do tamanho
	EndScale = 0.1, -- termina com esta fração (some)
	RiseSeconds = 0.35, -- tempo até o tamanho cheio (a skill dura ~1,75 s)
	SinkSeconds = 0.35, -- encolhe e afunda no fim
	Bob = 0.03, -- balanço vertical (fração da altura); 0 com movimento reduzido
	SinkDepth = 0.25, -- no fim, afunda esta fração da altura no chão
})
