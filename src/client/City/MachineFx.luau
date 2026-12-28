--!strict
-- Animação da Máquina Climática da praça: funil e faixas girando, partículas orbitando e piscando, cristais girando,
-- esfera do core pulsando e anéis saindo dos 4 canhões (números em MachineFxConfig, contas em Logic/MachineMotion).
-- Só desenho: as peças são Anchored, sem colisão, e a máquina só anima com a câmera por perto.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MachineFxConfig = require(Shared.Config.MachineFxConfig)
local MachineMotion = require(Shared.Logic.MachineMotion)
local ViewCone = require(Shared.Logic.ViewCone)

local MachineFx = {}

local cfg = MachineFxConfig
local cannon = cfg.Cannon :: MachineMotion.Cannon

type Item = { Part: BasePart, Rel: CFrame, Size: Vector3, Transparency: number }
type Machine = { Model: Model, Pivot: CFrame, Center: Vector3, Radius: number, Items: { [string]: Item } }

local PARTICLES, LENSES, RINGS = {}, {}, {} -- nomes prontos: montar texto a cada quadro gerava lixo
for i = 0, 15 do
	PARTICLES[i] = "Anim_Particle_" .. i
end
for c = 0, 3 do
	LENSES[c] = "Anim_Lens_" .. c
	RINGS[c] = {}
	for j = 0, 2 do
		RINGS[c][j] = `Anim_Ring_{c}_{j}`
	end
end

-- peças movidas de uma vez só no fim de cada máquina
local parts: { BasePart } = {}
local frames: { CFrame } = {}
local function move(part: BasePart, frame: CFrame)
	table.insert(parts, part)
	table.insert(frames, frame)
end

local machines: { Machine } = {}

local function attach(model: Instance)
	if not model:IsA("Model") then
		return
	end
	if not game:IsLoaded() then
		game.Loaded:Wait() -- máquina assada (Workspace.BakedMap) vem do servidor: espera as peças Anim_* chegarem
	end
	if model.Parent == nil then
		return
	end
	local items: { [string]: Item } = {}
	local pivot = model:GetPivot()
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 5) == "Anim_" then
			items[part.Name] = {
				Part = part,
				Rel = pivot:ToObjectSpace(part.CFrame),
				Size = part.Size,
				Transparency = part.Transparency,
			}
		end
	end
	local box, size = model:GetBoundingBox()
	-- folga: os anéis saem um pouco além dos canhões
	local radius = size.Magnitude / 2 * 1.2
	table.insert(machines, { Model = model, Pivot = pivot, Center = box.Position, Radius = radius, Items = items })
end

local function detach(model: Instance)
	for i = #machines, 1, -1 do
		if machines[i].Model == model then
			table.remove(machines, i)
		end
	end
end

local function spinAbout(item: Item, pivot: CFrame, angle: number)
	-- gira em torno do eixo vertical que passa pelo centro da máquina
	move(item.Part, pivot * CFrame.Angles(0, angle, 0) * item.Rel)
end

local function spinOwn(item: Item, pivot: CFrame, angle: number)
	-- gira em torno do eixo vertical que passa pelo centro da própria peça
	move(item.Part, pivot * CFrame.new(item.Rel.Position) * CFrame.Angles(0, angle, 0) * item.Rel.Rotation)
end

local function update(m: Machine, t: number)
	table.clear(parts)
	table.clear(frames)
	local items, pivot = m.Items, m.Pivot
	local turn = 2 * math.pi
	local spin: { [string]: number } = cfg.Spin :: any
	-- funil e faixas
	for _, name in { "Funnel", "Ribbon_0", "Ribbon_1", "Ribbon_2" } do
		local item = items["Anim_" .. name]
		if item then
			spinAbout(item, pivot, t * spin[name] * turn)
		end
	end
	-- cristais do core (cada um no próprio centro)
	for _, name in { "CrystalTop", "CrystalBot" } do
		local item = items["Anim_" .. name]
		if item then
			spinOwn(item, pivot, t * spin[name] * turn)
		end
	end
	-- esfera pulsando
	local sphere = items.Anim_Sphere
	if sphere then
		local k = MachineMotion.tri(t / cfg.Core.Period)
		sphere.Part.Size = sphere.Size * (1 + cfg.Core.Grow * k)
		sphere.Part.Transparency = sphere.Transparency - cfg.Core.Fade * k
	end
	-- partículas orbitando, piscando e subindo
	local orbit = t * spin.Orbit * turn
	for i = 0, 15 do
		local item = items[PARTICLES[i]]
		if item then
			local k = MachineMotion.tri(t / cfg.Particle.Period + (i * 7 % 40) / 40)
			move(item.Part, pivot * CFrame.new(0, cfg.Particle.Bob * k, 0) * CFrame.Angles(0, orbit, 0) * item.Rel)
			item.Part.Size = item.Size * (1 + cfg.Particle.Grow * k)
		end
	end
	-- canhões: lente pisca e 3 anéis saem em sequência
	local flash = MachineMotion.lensScale(cannon, t)
	for c = 0, 3 do
		local lens = items[LENSES[c]]
		if lens then
			lens.Part.Size = lens.Size * flash
		end
		local first, last = items[RINGS[c][0]], items[RINGS[c][2]]
		if first and last then
			local a, b = first.Rel.Position, last.Rel.Position
			for j = 0, 2 do
				local ring = items[RINGS[c][j]]
				if ring then
					local u = MachineMotion.ringProgress(cannon, t, j)
					local at = a + (b - a) * MachineMotion.ringLerp(cannon, 0, 1, u)
					move(ring.Part, pivot * CFrame.new(at) * ring.Rel.Rotation)
					ring.Part.Size = ring.Size * MachineMotion.ringScale(cannon, u)
				end
			end
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- perto o bastante e dentro da tela (a pose depende só do relógio: parar fora da tela não deixa salto)
local function shown(m: Machine, camera: Camera): boolean
	return (camera.CFrame.Position - m.Pivot.Position).Magnitude <= cfg.Range
		and not ViewCone.hides(camera, m.Center, m.Radius)
end

function MachineFx.init()
	for _, model in CollectionService:GetTagged(cfg.Tag) do
		task.spawn(attach, model)
	end
	CollectionService:GetInstanceAddedSignal(cfg.Tag):Connect(attach)
	CollectionService:GetInstanceRemovedSignal(cfg.Tag):Connect(detach)
	RunService.PreRender:Connect(function()
		if #machines == 0 then
			return
		end
		local camera = Workspace.CurrentCamera
		local t = os.clock()
		for _, m in machines do
			if camera == nil or shown(m, camera) then
				update(m, t)
			end
		end
	end)
end

return MachineFx
