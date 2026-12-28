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
	-- anel do alcance no chão: faixa de blocos na borda da zona de dano + disco fraco por dentro (mostra o range da skill)
	Range = table.freeze({
		Segments = 64,
		LowSegments = 32,
		Width = 0.035, -- espessura da faixa = fração do raio (mínimo MinWidth studs)
		MinWidth = 1.6,
		Color = table.freeze({ 150, 205, 255 }),
		Transparency = 0.25,
		Pulse = 0.12, -- variação da transparência do anel (pulsa devagar)
		PulseSeconds = 1.6,
		FillTransparency = 0.92, -- disco fraco dentro do alcance
		FillColor = table.freeze({ 90, 150, 235 }),
	}),
	-- microdestroços na chuva: pedacinhos dos destroços do jogo (ReplicatedStorage.SkillDebrisMeshes) girando em volta do olho
	-- e subindo devagar na parede de chuva. Só aparência.
	Debris = table.freeze({
		Count = 55, -- 27/12: metade das peças (escolha do usuário, opção C): cada uma custa ~10 µs por quadro
		MaxCount = 100,
		LowShare = 0.5,
		SizeMin = 0.7, -- studs (maior lado)
		SizeMax = 2.2,
		Orbit = 0.35, -- rad/s em volta do centro (sorteado, vários sentidos de variação)
		Rise = 9, -- studs/s para cima
		MaxHeight = 70, -- sobe até aqui e volta ao chão
		Tumble = 3, -- rad/s de giro de cada pedaço
		Colors = table.freeze({
			table.freeze({ 117, 136, 143 }),
			table.freeze({ 76, 92, 105 }),
			table.freeze({ 84, 112, 104 }),
			table.freeze({ 161, 111, 66 }),
		}),
		FadeFraction = 0.12, -- fração do ciclo (início/fim) em que o pedaço aparece/some
	}),
	-- chuva: clones da peça "Rain" do MODELO do tornado Hurricane (ReplicatedStorage.SkillAssets.Hurricane.Rain, MeshPart
	-- 7,1 x 3,1 x 7,6 com a paleta do Hurricane: os riscos de chuva que giram em volta do tornado). Caem na vertical da
	-- base da nuvem até o chão e voltam ao topo (pool reciclado). Sem partículas de fumaça nem névoa; respingos reutilizados no chão.
	Drops = table.freeze({
		Model = "Hurricane",
		Piece = "Rain",
		Scale = 5, -- x o tamanho da peça no modelo (o tornado lvl 15 usa ~6,7x); 5x = ~36 de largura x 15 de altura
		Pieces = 85, -- peças ao mesmo tempo em qualidade cheia no raio RefRadius (x Options.fxScale: Low metade); a queda é longa (~190 studs)
		RefRadius = 65, -- raio da zona no nível 15; zonas maiores ganham mais peças (até MaxRadiusBoost x)
		MaxRadiusBoost = 2.2,
		MaxPieces = 165, -- teto do pool
		RimShare = 0.16, -- fração das peças que cai na borda exata do alcance (parede de chuva que mostra o range)
		Speed = 170, -- studs/s
		Tilt = 6, -- graus de inclinação da peça (chuva levemente de lado)
		Spin = 1.2, -- giro máximo em volta do próprio eixo, rad/s (sorteado por peça, para os lados)
		OuterShare = 2 / 3,
		LowScale = 0.7,
		SplashGap = 3,
		SplashPhase = 0.10,
		Tint = table.freeze({ 161, 185, 220 }),
		SplashTint = table.freeze({ 182, 220, 248 }),
		CenterBias = 0.8, -- distribuição na metade interna do raio
		MaxRadius = 170, -- 20/12: a chuva cobre o raio REAL da zona de dano (antes travava em 56 e mentia sobre o range), studs
		Transparency = 0.25, -- a mesma da peça no modelo
		ReducedMotion = 0.5, -- fração das peças com movimento reduzido
		ReducedSpeed = 0.5, -- velocidade de queda com movimento reduzido
	}),
})
