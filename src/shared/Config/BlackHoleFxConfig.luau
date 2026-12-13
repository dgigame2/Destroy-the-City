--!strict
-- Visual do Black Hole do Void Storm (client/City/BlackHoleFx). Só aparência: dano, alcance e puxão em Config/SkillConfig.
-- Malha = assets/blender/build_blackhole.py -> BlackHole.glb (~20,5 studs de largura em escala 1), 10 peças separadas.
-- Cada peça é um MeshPart em ReplicatedStorage.Assets (assets/malhas.luau, "M_BlackHole_<Peça>").
-- Offset = centro da caixa da peça em relação ao centro do buraco negro (studs, escala 1, eixos do Roblox),
-- medido nas malhas importadas (o Roblox recentra cada malha na própria caixa e o import girou 180° em Y: X e Z trocam de sinal em relação ao Blender).

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

return table.freeze({
	Prefix = "M_BlackHole_", -- sem Esfera/Rim/Disco/Fitas em Assets, o SkillFx usa o visual antigo (Look "Hole")
	Texture = "rbxassetid://81094258125254", -- BlackHole_Palette.png (só nas peças com UseTexture; Neon fica sem textura)
	BaseWidth = 20.5, -- largura da malha inteira em escala 1
	SpanRadii = 2.2, -- largura total (fitas) = isto x o raio da zona; a zona já cresce com o Grow da skill
	Height = 4.5, -- centro do buraco negro acima do chão (studs em escala 1; escala junto)
	TiltDegrees = 18, -- inclinação do disco, fitas e pedras (o plano todo)
	StartScale = 0.15, -- nasce com esta fração do tamanho
	GrowSeconds = 0.6, -- tempo até o tamanho cheio
	ImplodeSeconds = 0.5, -- nos últimos segundos encolhe até 0 (fecha cada vez mais rápido)
	ImplodeSpin = 3, -- no fim o giro acelera até 1 + isto
	ReducedSpin = 0.25, -- movimento reduzido: giros x isto, sem balanço, sem aceleração no fim e já nasce cheio
	Pieces = table.freeze({
		Esfera = table.freeze({
			Offset = Vector3.zero,
			Material = Enum.Material.SmoothPlastic,
			Color = rgb(12, 6, 24),
			Transparency = 0,
			UseTexture = false,
			Spin = 0.4, -- rad/s em volta do Y do plano
		}),
		Rim = table.freeze({
			Offset = Vector3.zero,
			Material = Enum.Material.Neon,
			Color = rgb(214, 190, 255),
			Transparency = 0.15,
			UseTexture = false,
			Spin = 0, -- não gira: fica sempre de frente para a câmera
		}),
		Disco = table.freeze({
			Offset = Vector3.new(-0.4, 0.06, -0.34),
			Material = Enum.Material.Neon,
			Color = rgb(124, 70, 226),
			Transparency = 0.3,
			UseTexture = false,
			Spin = 2.4,
		}),
		Fitas = table.freeze({
			Offset = Vector3.new(-0.05, 0.4, -0.02),
			Material = Enum.Material.SmoothPlastic,
			Color = rgb(150, 104, 255),
			Transparency = 0.1,
			UseTexture = true,
			Spin = 1.3,
		}),
	}),
	Rocks = table.freeze({
		Count = 6, -- BlackHole_Pedra_01..06 (opcionais: sem elas o resto funciona)
		Offsets = table.freeze({
			Vector3.new(-9.17, 0.82, -0.98),
			Vector3.new(-3.31, 0.17, 10),
			Vector3.new(2.72, -1.24, 9.14),
			Vector3.new(10.19, -1.07, -0.92),
			Vector3.new(4.84, -1.01, -9.03),
			Vector3.new(-2.7, -1.2, -9.02),
		}),
		Material = Enum.Material.SmoothPlastic,
		Color = rgb(66, 56, 90),
		UseTexture = true,
		Orbit = 0.7, -- rad/s em volta do centro (cada pedra +-30%)
		Tumble = 1.5, -- rad/s girando em volta de si
		Bob = 0.35, -- sobe e desce (studs em escala 1)
	}),
	Light = table.freeze({
		Color = rgb(150, 80, 255),
		Brightness = 2,
		RangeRadii = 1.6, -- alcance = isto x o raio da zona (o Roblox corta em 60)
	}),
	Particles = table.freeze({
		Rate = 28, -- por segundo, x Options.fxScale()
		MinScale = 0.6, -- abaixo disso (qualidade Low = 0,5) não há partículas
		Color = rgb(180, 120, 255),
		Size = 0.35, -- studs em escala 1
		Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(0.5, 2),
		LightEmission = 1,
	}),
})
