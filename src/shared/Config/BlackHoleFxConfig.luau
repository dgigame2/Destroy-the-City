--!strict
-- Visual do Black Hole do Void Storm (client/City/BlackHoleFx). Só aparência: dano, alcance e puxão em Config/SkillConfig.
-- Camadas (assets/blackhole/make_textures.py gera as imagens; Esfera e Pedras vêm de assets/blender/build_blackhole.py):
--   núcleo (Esfera preta, Neon preto = sem reflexo) + halo + anel do horizonte (viram para a câmera) + dois discos de
--   faixas (inclinados, giram em velocidades diferentes) + pedras/filamentos em espiral + raios + poça de luz e onda no chão.
-- Tamanhos em studs na escala 1 (a escala final = largura pedida / BaseWidth).

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

return table.freeze({
	Prefix = "M_BlackHole_", -- Esfera e Pedra_01..06 em ReplicatedStorage.Assets; sem a Esfera usa uma bola Neon preta
	Texture = "rbxassetid://81094258125254", -- BlackHole_Palette.png (pedras)
	BaseWidth = 26, -- largura total (disco externo) em escala 1
	SpanRadii = 2.2, -- largura total = isto x o raio da zona; a zona já cresce com o Grow da skill
	Height = 4.5, -- centro do buraco negro acima do chão (studs em escala 1; escala junto)
	CoreDiameter = 6, -- esfera preta
	StartScale = 0.15, -- nasce com esta fração do tamanho
	GrowSeconds = 0.6, -- formação: tamanho cheio
	ChargeSeconds = 1, -- sobrecarga antes da implosão
	ImplodeSeconds = 0.5, -- implosão (últimos segundos)
	ImplodeSpin = 3, -- no fim o giro acelera até 1 + isto
	SpinSpeed = 1.625, -- giro x1,625 (1,3 x 1,25, pedido do Carlos): discos, pedras e filamentos; só o desenho
	ReducedSpin = 0.25, -- movimento reduzido: giros x isto, sem pulso, sem raios, e já nasce cheio
	Openness = 0.32, -- disco visto da câmera: abertura da elipse (seno do ângulo; 0 = de lado, 1 = de frente)
	Wobble = math.rad(2.5), -- balanço do plano do disco
	-- imagens (PNG com alfa, 512 px). Diâmetro em escala 1, giro rad/s (interno gira mais rápido), brilho da SurfaceGui
	Images = table.freeze({
		Halo = "rbxassetid://134391470215485",
		Photon = "rbxassetid://123895568737259",
		DiscInner = "rbxassetid://105589603964668",
		DiscOuter = "rbxassetid://85716681698830",
		Shock = "rbxassetid://108085407575619",
		Pool = "rbxassetid://106963422143223",
		Bolt = "rbxassetid://105292125411766",
	}),
	Layers = table.freeze({
		Halo = table.freeze({ Diameter = 17, Alpha = 0.5, Brightness = 1.8 }),
		Photon = table.freeze({ Diameter = 13.4, Alpha = 1, Brightness = 3.2 }),
		DiscInner = table.freeze({ Diameter = 19, Spin = 3.4, Alpha = 1, Brightness = 3 }),
		DiscOuter = table.freeze({ Diameter = 26, Spin = 1.3, Alpha = 0.85, Brightness = 2.2 }),
	}),
	Core = table.freeze({
		Color = rgb(0, 0, 0),
		Behind = 0.06, -- o halo e o anel ficam um pouco atrás do núcleo (fração da escala)
	}),
	Rocks = table.freeze({
		Counts = table.freeze({ Low = 4, Medium = 8, High = 14 }), -- x o limite de fxScale
		Color = rgb(58, 46, 84),
		Life = NumberRange.new(1.5, 2.4), -- segundos para cair do raio externo ao núcleo
		Radius = NumberRange.new(0.6, 1.05), -- raio inicial em frações do disco externo
		Twist = NumberRange.new(2.2, 3.6), -- giro total (k da espiral) ~ voltas
		Height = 1.6, -- dispersão vertical (escala 1)
		StopBefore = 0.7, -- para de lançar pedras novas estes segundos antes do fim
		Scale = NumberRange.new(0.45, 1.1), -- cada pedra tem o tamanho dela (x tamanho da malha)
		Squash = NumberRange.new(0.5, 1.5), -- e achata/estica em cada eixo (formas diferentes)
		MaxStuds = 3.2, -- nenhum lado passa disto (teto absoluto, não escala com o raio da zona)
		CameraClear = 12, -- pedra/filamento mais perto da câmera que isto some (nada em primeiro plano)
		BusyShare = 0.3, -- com prédios entrando no núcleo ficam só esta fração das pedras (as estruturas são a estrela)
		BusyAt = 4, -- prédios em voo que já mostram o mínimo de pedras
	}),
	Filaments = table.freeze({
		Counts = table.freeze({ Low = 3, Medium = 7, High = 12 }),
		Color = ColorSequence.new(rgb(255, 245, 255), rgb(150, 90, 255)),
		Life = NumberRange.new(1.0, 1.8),
		Width = 0.5, -- escala 1
		Trail = 0.4, -- segundos de rastro
	}),
	Lightning = table.freeze({
		Counts = table.freeze({ Low = 0, Medium = 2, High = 4 }),
		Color = ColorSequence.new(rgb(255, 255, 255), rgb(176, 110, 255)),
		Width = 0.35,
		Every = 0.11, -- segundos entre mudar de forma (nunca mais rápido que ~9 Hz)
		SuckChance = 0.1, -- chance de acender cada raio na sucção (sobe na sobrecarga)
		ChargeChance = 0.85,
	}),
	Ground = table.freeze({
		PoolDiameter = 3.2, -- x o raio da zona; luz violeta que "pinta" o chão
		PoolAlpha = 0.55,
		PreBurstAlpha = 1 / 3,
		ShockFrom = 0.4, -- onda de choque: de x a y vezes o raio da zona
		ShockTo = 3.0,
	}),
	Light = table.freeze({
		Color = rgb(160, 96, 255),
		Flash = rgb(246, 230, 255),
		Brightness = 2.5,
		FlashBrightness = 6,
		RangeRadii = 2.2, -- alcance = isto x o raio da zona (o Roblox corta em 60)
		FlashPeak = 0.25, -- pico do flash na implosão (0..1 da fase)
	}),
	-- construções sugadas até o núcleo (client/City/WreckPresenter + Logic/HoleSwallow) e o fim da skill
	Suck = table.freeze({
		MinSeconds = 0.65, -- duração por construção (adapta à distância e ao porte)
		MaxSeconds = 1.05,
		NearSeconds = 0.4, -- objeto já perto do núcleo: movimento curto
		NearRadii = 2.5, -- "perto" = menos que isto x raio da esfera
		SecondsPerStud = 0.004,
		PerHeight = 0.004,
		LateSeconds = 0.4, -- confirmação chegou depois do fim do buraco: fecha rápido no último centro
		MinLeft = 0.15, -- restando menos que isto de buraco, a construção nem começa a ser sugada (cai normal)
		Stagger = 0.06, -- início de cada construção varia até isto (fluxo)
		TiltMin = 6, -- inclinação inicial para o núcleo (graus)
		TiltMax = 12,
		Turns = 0.38, -- arco parcial no sentido do disco (voltas)
		Lift = 0.35, -- sobe do lote em arco: fração da distância (até LiftMax)
		LiftMax = 18,
		BreakAt = 0.5, -- aqui parte em telhado e parede
		RoofSpeed = 1.18, -- o telhado chega primeiro
		WallSpeed = 1,
		ShardSpeed = 1.3,
		ShrinkFrom = 0.85, -- só aperta/afina nos últimos 15%
		EndScale = 0.2,
		ScaleStep = 0.05,
		CameraClear = 14, -- peça de construção mais perto da câmera que isto acaba na hora (nada contra a câmera)
		RoofSplit = 0.62, -- partes acima desta fração da altura viram o telhado (o resto é a parede)
		-- cacos novos (nada de cubo: sempre achatados ou compridos). { x, y, z em studs, de que cor }
		Kinds = table.freeze({
			table.freeze({ X = 1.3, Y = 0.1, Z = 0.85, Role = "Roof" }), -- telha
			table.freeze({ X = 2, Y = 1.3, Z = 0.1, Role = "Wall" }), -- painel de fachada
			table.freeze({ X = 0.22, Y = 0.22, Z = 2.6, Role = "Dark" }), -- viga estreita
			table.freeze({ X = 0.12, Y = 0.5, Z = 1.8, Role = "Roof" }), -- lasca
			table.freeze({ X = 0.3, Y = 0.04, Z = 0.3, Role = "Glass" }), -- caco de vidro
		}),
		Dark = rgb(70, 64, 60),
		Glass = rgb(150, 200, 235),
		LooseLead = 1.4, -- a telha que se solta primeiro anda tantas vezes mais rápido que a casa
		PieceMax = 3.2, -- teto absoluto de cada caco (studs)
		PieceFootprint = 0.35, -- e no máximo esta fração da menor medida da construção
		Pieces = table.freeze({ Low = 0, Medium = 3, High = 6 }), -- cacos por construção ao quebrar
		MaxPieces = table.freeze({ Low = 0, Medium = 40, High = 90 }), -- cacos ao mesmo tempo
		Violet = rgb(176, 110, 255), -- a luz violeta chega nas bordas ao chegar perto do núcleo
		VioletFrom = 0.6,
		Light = rgb(200, 150, 255), -- pulso de luz localizado no fim
		LightBrightness = 4,
		LightRange = 26,
		Sound = table.freeze({ Pitch = 0.55, Volume = 0.55 }), -- som grave curto no fim
	}),
	-- explosão do fim (BlackHoleFx.explode): supernova roxa em camadas. Paleta: Void #100520, DarkPurple #390080, Violet #7900FF,
	-- Neon #B52BFF, Magenta #F14FFF, Lavender #E3B5FF, White #FFFFFF. Sem blocos gigantes nem esfera branca sólida.
	Explosion = table.freeze({
		Seconds = 1.1, -- vida de tudo
		Speed = 1.3, -- animação final x1,3 (dura Seconds / Speed); o golpe final é instantâneo no servidor
		SizeScale = 1.3, -- TAMANHO da explosão final x1,3 (clarão, halo, raios, casca, detritos, anel, poça, luz); só ela
		Scale = 2.6, -- multiplica as medidas fixas do código (grossura, placas, detritos, espiral, relâmpagos)
		RefRadius = 31.3, -- raio do tornado (nível 18) em que as medidas abaixo foram feitas; escala junto com o raio
		Lift = 14, -- o núcleo já fechou rente ao chão: sobe esta altura para não ficar dentro do chão
		Void = rgb(16, 5, 32),
		DarkPurple = rgb(57, 0, 128),
		Violet = rgb(121, 0, 255),
		Neon = rgb(181, 43, 255),
		Magenta = rgb(241, 79, 255),
		Lavender = rgb(227, 181, 255),
		White = rgb(255, 255, 255),
		CoreSize = 9, -- núcleo branco pequeno (studs)
		GlowSize = 46, -- brilho violeta translúcido
		Beams = table.freeze({ Low = 4, Medium = 7, High = 10 }),
		BeamLen = NumberRange.new(26, 62),
		Streaks = table.freeze({ Low = 2, Medium = 5, High = 9 }),
		Shell = table.freeze({ Low = 5, Medium = 10, High = 14 }),
		ShellSpeed = NumberRange.new(65, 115),
		Debris = table.freeze({ Low = 4, Medium = 10, High = 16 }),
		DebrisSpeed = NumberRange.new(70, 150),
		Gravity = 120,
		Bolts = table.freeze({ Low = 0, Medium = 3, High = 5 }),
		Sparks = table.freeze({ Low = 0, Medium = 36, High = 60 }),
		SparkSpeed = NumberRange.new(80, 190),
		RingRadius = 71, -- raio final da onda de choque no chão
		Blur = 5, -- borrão máximo perto da câmera
		BlurSeconds = 0.3,
		Darken = 0.12, -- escurecida local da tela (some em ~1 s)
		ShakeRange = 220, -- a tremida cai a zero a esta distância da câmera
		Light = 12,
		LightRange = 60,
	}),
	-- pós-processamento PRÓPRIO (ColorCorrection/Bloom criados só enquanto há buraco; nunca toca nos de Lighting)
	Grade = table.freeze({
		Near = 1.5, -- x raio da zona: perto disso vale tudo
		Far = 9, -- x raio da zona: longe disso vale 0
		Brightness = -0.1, -- escurece o mundo um pouco
		Contrast = 0.12,
		Saturation = -0.12,
		Tint = rgb(226, 214, 255),
		FlashBrightness = 0.05, -- clarão na implosão
		BloomIntensity = 0.4,
		BloomSize = 26,
		BloomThreshold = 0.95,
		FadeSeconds = 0.35, -- entrada/saída suave de cada buraco
		Stale = 0.6, -- fonte sem atualização por tanto tempo some sozinha (jogador morreu/saiu)
	}),
})
