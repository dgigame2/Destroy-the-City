--!strict
-- Visual da chuva do Hurricane / Eye of the Storm (client/City/RainFx). Só aparência: área, duração, dano e recarga em Config/SkillConfig.
-- A nuvem reaproveita as malhas do raio nível 12 (LightningFxConfig.Cloud: Mesh, BoltsMesh, Texture, offsets).

return table.freeze({
	HeightLikeSkill = 4, -- a nuvem fica na altura da nuvem do raio (skill 4, Thunder Strike) no nível abaixo (client/City/RainFx lê LightningFxConfig, ~190 studs)
	HeightLikeLevel = 12,
	CloudFraction = 2, -- largura = fração do raio da zona, bem larga para continuar grande de longe na altura do raio -- largura da nuvem = fração do raio da zona (entre Min e MaxWidth)
	CloudColor = table.freeze({ 90, 125, 190 }), -- azul de nuvem de chuva (multiplica a textura da paleta)
	MinWidth = 120,
	MaxWidth = 240,
	CloudFlatten = 0.65, -- achata a nuvem na vertical (escala Y) para ela caber na câmera sem perder a largura
	Follow = 3.5, -- suavização da nuvem atrás do tornado (maior = cola mais)
	SwaySeconds = 6, -- balanço lento da nuvem: ida e volta
	SwayStuds = 4,
	SwayTilt = 3, -- graus
	GrowSeconds = 0.9, -- nasce em 30% do tamanho e cresce até 100%
	ShrinkSeconds = 0.9, -- e encolhe no fim
	StartScale = 0.3,
	EndScale = 0.1,
	BoltsEvery = table.freeze({ 1.4, 3 }), -- segundos entre piscadas dos raios finos (sorteio)
	BoltsFlash = 0.14, -- duração de cada piscada
	Glow = 3, -- brilho azul-violeta frio na base da nuvem durante a piscada (PointLight)
	GlowColor = table.freeze({ 110, 140, 255 }),
	GlowRange = 120,
	-- nuvem de reserva (sem a malha no place): bolas escuras achatadas
	FallbackBalls = 6,
	FallbackColor = table.freeze({ 70, 76, 94 }),
	-- chuva: clones da peça "Rain" do MODELO do tornado Hurricane (ReplicatedStorage.SkillAssets.Hurricane.Rain, MeshPart
	-- 7,1 x 3,1 x 7,6 com a paleta do Hurricane: os riscos de chuva que giram em volta do tornado). Caem na vertical da
	-- base da nuvem até o chão e voltam ao topo (pool reciclado). Sem partículas de fumaça, sem névoa, sem respingos.
	Drops = table.freeze({
		Model = "Hurricane",
		Piece = "Rain",
		Scale = 5, -- x o tamanho da peça no modelo (o tornado lvl 15 usa ~6,7x); 5x = ~36 de largura x 15 de altura
		Pieces = 70, -- peças ao mesmo tempo em qualidade cheia (x Options.fxScale: Low metade); a queda é longa (~190 studs)
		MaxPieces = 100, -- teto do pool
		Speed = 170, -- studs/s
		Tilt = 6, -- graus de inclinação da peça (chuva levemente de lado)
		Spin = 1.2, -- giro máximo em volta do próprio eixo, rad/s (sorteado por peça, para os lados)
		CenterBias = 0.8, -- 1 = espalha igual pela zona; menor que 1 = mais peças perto do tornado (o que a câmera vê)
		MaxRadius = 56, -- (era 70; -20%) -- a chuva cobre no máximo esse raio em volta do tornado, studs
		Transparency = 0.25, -- a mesma da peça no modelo
		ReducedMotion = 0.5, -- fração das peças com movimento reduzido
		ReducedSpeed = 0.5, -- velocidade de queda com movimento reduzido
	}),
})
