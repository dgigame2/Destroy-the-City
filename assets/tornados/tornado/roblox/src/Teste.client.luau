-- Mede o custo com 1 e com 16 tornados e depois mostra a referência (esquerda) e o novo (direita). Resultado em workspace:GetAttribute("Resultado").
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Novo = require(game.ReplicatedStorage:WaitForChild("Novo"):WaitForChild("Tornado"))
local Referencia = require(game.ReplicatedStorage:WaitForChild("Referencia"):WaitForChild("Tornado")) -- o Breeze novo (assets/tornados/breeze)
local AtualBreeze = require(game.ReplicatedStorage:WaitForChild("AtualBreeze"))
local Atual = require(game.ReplicatedStorage:WaitForChild("Atual")) -- o Tornado que está no jogo
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 50
Novo.load()
local Dust = require(game.ReplicatedStorage:WaitForChild("DustNovo"):WaitForChild("Tornado")) -- Dust Devil aprovado
Dust.load()
Referencia.load()

local H, lines = 30, {}
local function look(from, to)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(from, to)
end

local function bench(label, count, lite, kind)
	local Novo = kind or Novo
	local list = {}
	for i = 1, count do
		list[i] = Novo.new(H, lite and i > 1, i)
	end
	look(Vector3.new(0, 70, 150), Vector3.new(0, 10, 0))
	local t0, cost, frames, draw, tri, gpu, cpu = os.clock(), 0, 0, 0, 0, 0, 0
	while os.clock() - t0 < 4 do
		local dt = RunService.RenderStepped:Wait()
		local t = os.clock() - t0
		local a = os.clock()
		for i, tor in list do
			Novo.update(tor, Vector3.new(((i - 1) % 4 - 1.5) * 34, 0, -math.floor((i - 1) / 4) * 34), t + i, dt)
		end
		if t > 1 then
			cost += os.clock() - a
			frames += 1
			draw += Stats.SceneDrawcallCount
			tri += Stats.SceneTriangleCount
			gpu += Stats.RenderGPUFrameTime
			cpu += Stats.RenderCPUFrameTime
		end
	end
	for _, tor in list do
		Novo.destroy(tor)
	end
	table.insert(lines, string.format("%s n=%d script=%.3fms draw=%.0f tri=%.0f gpu=%.2fms cpu=%.2fms fps=%.0f",
		label, count, cost / math.max(frames, 1) * 1000, draw / frames, tri / frames, gpu / frames * 1000, cpu / frames * 1000, frames / 3))
	workspace:SetAttribute("Resultado", table.concat(lines, "\n"))
	task.wait(0.3)
end

if not workspace:GetAttribute("SemMedida") then
	bench("vazio", 0, false)
	bench("um", 1, false)
	bench("um+15 leves", 16, true)
	bench("breeze um", 1, false, Referencia)
	bench("breeze um+15 leves", 16, true, Referencia)
end
workspace:SetAttribute("Pronto", true)

local novo, referencia, atual, atualBreeze = Novo.new(H, false, 1), Referencia.new(H, false, 1), Atual.new(H), AtualBreeze.new(H)
local dust = Dust.new(H, false, 1)
local t = 0
RunService.RenderStepped:Connect(function(dt)
	t += dt
	local mode = workspace:GetAttribute("Modo") or "parado"
	local x = 0
	if mode == "andar" then -- 22 studs/s com viradas bruscas, como o jogador faz
		local c = t % 8
		x = if c < 2 then -22 + 22 * c elseif c < 3 then 22 elseif c < 5 then 22 - 22 * (c - 3) else -22
	end
	local shot = workspace:GetAttribute("Camera") or "jogo"
	cam.FieldOfView = 50
	local alone = shot == "perto" or shot == "solo"
	local side = if alone then Vector3.zero else Vector3.new(24, 0, 0)
	if shot == "jogo" then
		look(Vector3.new(0, 62, 92), Vector3.new(0, 13, 0))
	elseif shot == "jogador" then -- câmera do jogo: FOV 70, inclinada para baixo como o jogador costuma jogar
		cam.FieldOfView = 70
		look(Vector3.new(0, 62, 46), Vector3.new(0, 15, 0))
	elseif shot == "solo" then -- só o novo, na distância em que o jogo enquadra o próprio tornado
		cam.FieldOfView = 70
		look(Vector3.new(0, 47, 31), Vector3.new(0, 16, 0))
	elseif shot == "frente" then
		look(Vector3.new(0, 16, 85), Vector3.new(0, 16, 0))
	elseif shot == "topo" then
		look(Vector3.new(0, 105, 0.1), Vector3.zero)
	elseif shot == "perto" then
		look(Vector3.new(-14, 30, 48), Vector3.new(0, 19, 0))
	end
	local walk, away = Vector3.new(x * 0.8, 0, 0), Vector3.new(0, -400, -600)
	local par = workspace:GetAttribute("Par") -- "jogo": o do jogo à esquerda, o novo à direita; "novos": Breeze novo à esquerda; "trio": Breeze, Dust Devil e Tornado novos
	local breeze, trio = par == "breeze", par == "trio"
	local new, old = side + walk, (if alone then away else -side) + walk
	if trio then
		new, old = Vector3.new(38, 0, 0), Vector3.new(-38, 0, 0)
		cam.CFrame *= CFrame.new(0, 0, 22)
	end
	Novo.update(novo, if breeze then away else new, t, dt)
	Atual.update(atual, if breeze or trio or par == "novos" then away else old, dt)
	Referencia.update(referencia, if breeze then new elseif trio or par == "novos" then old else away, t, dt)
	Dust.update(dust, if trio then Vector3.zero else away, t, dt)
	AtualBreeze.update(atualBreeze, if breeze then old else away, dt)
end)
