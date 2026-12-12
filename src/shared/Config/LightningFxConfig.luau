--!strict
-- Visual do raio do Supertornado (client/City/LightningFx). Só aparência: área, dano e recarga em Config/SkillConfig.

return table.freeze({
	Height = 140, -- studs: de onde o raio cai (no mínimo 6x o raio da área)
	Segments = 14, -- trechos do zigue-zague (Low: metade)
	Jitter = 7, -- desvio lateral de cada ponto, studs
	Core = 0.9, -- espessura do miolo branco, studs
	Glow = 3, -- espessura do brilho azulado em volta
	Branches = 3, -- galhos saindo do raio (Low: nenhum)
	Seconds = 0.45, -- o raio some nesse tempo
	Flicker = 0.1, -- segundo clarão (desligado no movimento reduzido)
	RingSegments = 36, -- anel fino no raio exato da área (Low: metade)
	RingWidth = 0.6,
	RingSeconds = 0.8, -- anel depois do golpe
	Sparks = 40,
	Light = 6, -- clarão: PointLight (nada na frente da câmera)
	LightRange = 60,
	ShakeRange = 300, -- studs: a tremida some com a distância da câmera
	White = table.freeze({ 240, 250, 255 }),
	Blue = table.freeze({ 110, 180, 255 }),
})
