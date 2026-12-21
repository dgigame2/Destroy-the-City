--!strict
-- Visual do raio do Supertornado (client/City/LightningFx). Só aparência: área, dano e recarga em Config/SkillConfig.

return table.freeze({
	Height = 140, -- studs: de onde o raio cai (no mínimo 6x o raio da área)
	Segments = 16, -- trechos do zigue-zague (Low: metade)
	Jitter = 8, -- desvio lateral de cada ponto, studs
	Core = 1.8, -- espessura do miolo branco, studs
	Glow = 5, -- halo azul em volta
	Halo = 9, -- halo violeta de fora (Low: nenhum)
	Branches = 6, -- galhos em zigue-zague saindo do raio (Low: 2)
	BranchSegments = 4, -- trechos de cada galho
	Seconds = 0.5, -- o raio some nesse tempo
	Flicker = 0.09, -- segundo clarão (desligado no movimento reduzido)
	Sparks = 70,
	Light = 10, -- clarão: PointLight (nada na frente da câmera)
	LightRange = 80,
	FlashSeconds = 0.3, -- bola de clarão no impacto
	FlashSize = 0.42, -- diâmetro final = FlashSize x raio da área
	ShakeRange = 300, -- studs: a tremida some com a distância da câmera
	White = table.freeze({ 245, 250, 255 }),
	Blue = table.freeze({ 110, 180, 255 }),
	Violet = table.freeze({ 150, 100, 255 }),
	Warning = table.freeze({
		Sides = 8,
		Lift = 0.32,
		Height = 0.09,
		Width = 0.045,
		MinWidth = 0.42,
		DashLength = 0.56,
		Dark = table.freeze({ 19, 30, 61 }),
	}),
	-- nuvem de tempestade em cima do ponto do golpe
	Cloud = table.freeze({
		Mesh = "M_CloudV4", -- malha em ReplicatedStorage.Assets (assets/malhas.luau); sem ela vale a nuvem de bolas
		BoltsMesh = "M_CloudV4Bolts", -- raios finos da nuvem (Neon, piscam no golpe)
		Texture = "rbxassetid://112726398568713", -- Cloud_v4_Palette.png
		-- centro da caixa de cada malha em relação à origem (centro da base), medido no import (X/Z já com o giro de 180° do import)
		CloudOffset = table.freeze({ 0.03, 7.485, -0.01 }),
		BoltsOffset = table.freeze({ -0.1, 1.981, -5.599 }),
		MeshWidth = 32, -- largura da malha original, studs (a nuvem é escalada para a largura pedida)
		BoltsColor = table.freeze({ 235, 225, 255 }), -- branco-lilás dos raios
		BoltsFlashes = 3, -- piscadas dos raios no golpe
		BoltsFlashSeconds = 0.06, -- cada piscada
		BoltsTransparency = 0.25,
		GlowRange = 90, -- PointLight roxa embaixo da nuvem
		Blobs = 7, -- bolas por nuvem (Low: 4)
		Size = 1.5, -- largura da nuvem = Size x raio da área (mínimo MinWidth)
		MinWidth = 60,
		Height = 0.85, -- altura da nuvem = Height x altura do raio
		FadeIn = 0.35,
		FadeOut = 0.6,
		Drift = 5, -- studs que a nuvem anda devagar enquanto dura
		Dark = table.freeze({ 38, 42, 58 }),
		Lit = table.freeze({ 190, 180, 255 }), -- cor no clarão
		Transparency = 0.1,
	}),
})
