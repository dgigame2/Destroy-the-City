--!strict
-- Animação da Máquina Climática da praça (client/City/MachineFx + Logic/MachineMotion). Só visual.
-- Tempos em segundos; giros em voltas por segundo (negativo = sentido contrário).
return table.freeze({
	Tag = "ClimateMachine", -- CityWorld põe a tag no modelo; o cliente anima quem tiver ela
	Height = 93, -- altura em repouso, mantendo a base no pivô da praça
	Range = 400, -- só anima com a câmera a até X studs da máquina
	Spin = table.freeze({
		Funnel = 0.6,
		Ribbon_0 = 0.6,
		Ribbon_1 = -0.4,
		Ribbon_2 = 0.4,
		Orbit = 0.4, -- partículas em volta do funil
		CrystalTop = 0.2,
		CrystalBot = -0.2,
	}),
	Particle = table.freeze({
		Period = 1.7, -- um ciclo de pisca/subida
		Grow = 0.5, -- +50% de tamanho no pico
		Bob = 0.33, -- studs de subida no pico
	}),
	Core = table.freeze({
		Period = 1.25, -- batida da esfera
		Grow = 0.07,
		Fade = 0.1, -- a esfera fica um pouco menos transparente no pico
	}),
	Cannon = table.freeze({
		Cycle = 2.5, -- tempo de cada anel sair do canhão
		Stagger = 1 / 3, -- defasagem entre os 3 anéis de um canhão
		FlashAt = 0.1, -- fração do ciclo em que a lente chega ao pico
		Flash = 0.18,
		Before = 1, -- anel nasce a 1x o espaço entre anéis, antes do primeiro
		After = 0.6, -- e some a 0,6x depois do último
		GrowFrom = 0.3,
		GrowTo = 1.5,
		FadeIn = 0.08,
		FadeOut = 0.15,
	}),
})
