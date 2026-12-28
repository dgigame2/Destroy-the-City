local TidalWave = require("../src/shared/Logic/TidalWave")
local Visual = require("../src/shared/Config/TidalWaveFxConfig")
local Frames24 = require("../src/shared/Config/TidalWave24Frames")
local Skills = require("../src/shared/Logic/Skills")
local SkillConfig = require("../src/shared/Config/SkillConfig")

return function(t)
	local function near(a: number, b: number)
		t.truthy(math.abs(a - b) < 1e-6)
	end

	t.test("onda: nasce pequena, chega ao cheio e some no fim", function()
		near(TidalWave.scale(0, 1.75, 0.25, 0.3, 0.2, 0.1), 0.2)
		near(TidalWave.scale(0.25, 1.75, 0.25, 0.3, 0.2, 0.1), 1)
		near(TidalWave.scale(1, 1.75, 0.25, 0.3, 0.2, 0.1), 1)
		near(TidalWave.scale(1.75, 1.75, 0.25, 0.3, 0.2, 0.1), 0.1)
	end)

	t.test("onda: cresce sem voltar atrás e fica sempre entre o fim e 1", function()
		local last = 0
		for i = 0, 25 do
			local s = TidalWave.scale(i / 100, 1.75, 0.25, 0.3, 0.2, 0.1)
			t.truthy(s >= last and s <= 1)
			last = s
		end
		for i = 0, 175 do
			local s = TidalWave.scale(i / 100, 1.75, 0.25, 0.3, 0.2, 0.1)
			t.truthy(s >= 0.1 and s <= 1)
		end
	end)

	t.test("onda: movimento reduzido (start 1) já nasce do tamanho cheio", function()
		near(TidalWave.scale(0, 1.75, 0.25, 0.3, 1, 1), 1)
	end)

	t.test("onda: a névoa da crista cresce só na janela final", function()
		local duration = 1.375
		near(TidalWave.fold(duration - Visual.SinkSeconds, duration, Visual.SinkSeconds), 0)
		near(TidalWave.fold(duration - Visual.SinkSeconds * 0.5, duration, Visual.SinkSeconds), 0.25)
		near(TidalWave.fold(duration, duration, Visual.SinkSeconds), 1)
		near(TidalWave.fold(duration + 1, duration, Visual.SinkSeconds), 1)
	end)

	t.test("onda: quadros da quebra andam para a frente, do 1 ao último da timeline", function()
		local last = 0
		for i = 0, 100 do
			local f = TidalWave.frame(i / 100 * 1.375, 1.375, Visual.Timeline)
			t.truthy(f >= last and f >= 1 and f <= #Visual.Frames)
			last = f
		end
		near(TidalWave.frame(0, 1.375, Visual.Timeline), 1)
		near(last, 10)
		near(#Visual.Frames, 12)
	end)

	t.test("onda: yaw põe +Z (frente da malha no Studio) na direção pedida", function()
		for _, d in { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 }, { 0.6, -0.8 } } do
			local yaw = TidalWave.yaw(d[1], d[2])
			-- Rotação em Y: +Z vira (sin, cos)
			near(math.sin(yaw), d[1])
			near(math.cos(yaw), d[2])
		end
	end)

	t.test("onda: 24 quadros e 12 de reserva cabem no raio de dano em todo o percurso", function()
		local def = SkillConfig[6]
		t.equal(def.Name, "Tidal Surge")
		local duration = Skills.duration(def)
		near(duration, 1.71875)
		t.truthy(def.Hit == nil) -- a mesma zona para desenho e dano
		for _, casterRadius in { 5, 12, 27 } do
			local moving = Skills.zones(def, duration, 0, 0, 0, 0, 1, 0, casterRadius)[1]
			near(moving.R, casterRadius * 1.4)
			near(moving.X, casterRadius * 6.875)
			for _, bank in { Frames24, Visual.Frames } do
				for _, frame in bank do
					for _, growth in { Visual.StartScale, 1 } do
						local x, y, z = TidalWave.frameScale(moving.R, growth, Visual.RefSize, Visual.BodySpan)
						local width, depth = frame.Size[1] * x, frame.Size[3] * z
						local offsetX, offsetZ = frame.Center[1] * x, frame.Center[3] * z
						local fit = TidalWave.fitRadius(moving.R, offsetX, offsetZ, width, depth)
						local cornerX = (math.abs(offsetX) + width / 2) * fit
						local cornerZ = (math.abs(offsetZ) + depth / 2) * fit
						t.truthy(cornerX ^ 2 + cornerZ ^ 2 <= moving.R ^ 2 + 1e-6)
						t.truthy(fit * width <= 1.56 * moving.R + 1e-6)
						t.truthy(frame.Size[2] * y <= 0.84 * moving.R + 1e-6)
					end
				end
			end
		end
	end)

	t.test("onda: tamanho e centro mudam sem saltos entre as malhas", function()
		local timeline = TidalWave.timeline24(Visual.Timeline, Visual.ImpactFrame)
		local duration = Skills.duration(SkillConfig[6])
		local lastSize, lastCenter
		for i = 0, 120 do
			local position = TidalWave.position(duration * i / 120, duration, timeline)
			local size, center = TidalWave.box(Frames24, position)
			if lastSize then
				for axis = 1, 3 do
					t.truthy(math.abs(size[axis] - lastSize[axis]) < 0.6) -- antes: até 2,58 de uma vez
					t.truthy(math.abs(center[axis] - lastCenter[axis]) < 0.6)
				end
			end
			lastSize, lastCenter = size, center
		end
		local size = TidalWave.box(Frames24, #Frames24)
		near(size[1], Frames24[#Frames24].Size[1])
	end)

	t.test("onda: espuma descentralizada de avanço e impacto usa o seu próprio raio", function()
		local radius = SkillConfig[6].Burst.Size * 12
		near(radius, 18)
		local inside, room = TidalWave.fitRadius(radius, 0, 0, 12, 16)
		near(inside, 1)
		near(room, 8)
		local x, z, width, depth = 5, -12, 14, 10
		local fit, edgeRoom = TidalWave.fitRadius(radius, x, z, width, depth)
		t.truthy(fit < 1)
		near(math.sqrt(((math.abs(x) + width / 2) * fit) ^ 2 + ((math.abs(z) + depth / 2) * fit) ^ 2), radius)
		near(edgeRoom, 0)
	end)
end
