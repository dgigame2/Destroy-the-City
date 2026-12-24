--!strict
-- A câmera atravessa as construções (sem colisão no cliente, ver TornadoClient.watchCity), então a que fica
-- entre ela e o tornado, ou em volta dela, fica transparente inteira. Só LocalTransparencyModifier.
-- Cada construção entra numa grade quando é montada: a cidade nunca é varrida por frame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Occlusion = require(Shared.Logic.Occlusion)
local SpatialGrid = require(Shared.Logic.SpatialGrid)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)

local cfg = TornadoConfig.Occlusion
local localPlayer = Players.LocalPlayer

type Entry = {
	Model: Model,
	CFrame: CFrame,
	Half: Vector3,
	Alpha: number,
	Blocking: boolean,
	Touched: { [Instance]: boolean },
}

local OcclusionFade = {}

local grid = SpatialGrid.new(cfg.Cell)
local entries: { [number]: Entry } = {}
local ids: { [Model]: number } = {}
local active: { [Entry]: boolean } = {} -- só as que estão sumindo ou voltando
local nextId = 0

local function paint(entry: Entry)
	local value = entry.Alpha * cfg.Transparency
	for instance in entry.Touched do
		(instance :: any).LocalTransparencyModifier = value
	end
end

-- Peças que entraram depois (detalhes do LOD voltando) também são pegas.
local function collect(entry: Entry)
	for _, d in entry.Model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			entry.Touched[d] = true
		end
	end
end

local function add(model: Model)
	if ids[model] or model:GetAttribute("BuildingId") == nil then
		return
	end
	local cframe, size = model:GetBoundingBox()
	if size.Y < cfg.MinHeight then
		return
	end
	nextId += 1
	ids[model] = nextId
	entries[nextId] = { Model = model, CFrame = cframe, Half = size / 2, Alpha = 0, Blocking = false, Touched = {} }
	local half = size / 2
	local r, u, l = cframe.RightVector, cframe.UpVector, cframe.LookVector
	local x = math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z
	local z = math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
	local p = cframe.Position
	SpatialGrid.insert(grid, nextId, p.X - x, p.Z - z, p.X + x, p.Z + z)
end

local function remove(model: Model)
	local id = ids[model]
	if id == nil then
		return
	end
	local entry = entries[id]
	entry.Alpha = 0
	paint(entry)
	active[entry] = nil
	entries[id] = nil
	ids[model] = nil
	SpatialGrid.remove(grid, id)
end

local function blocks(entry: Entry, from: Vector3, to: Vector3, margin: number): boolean
	local a = entry.CFrame:PointToObjectSpace(from)
	local b = entry.CFrame:PointToObjectSpace(to)
	local h = entry.Half
	return Occlusion.segmentHitsBox(a.X, a.Y, a.Z, b.X, b.Y, b.Z, h.X + margin, h.Y + margin, h.Z + margin)
end

local function check()
	for entry in active do
		entry.Blocking = false
	end
	local camera = Workspace.CurrentCamera
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if camera == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	local radius = Tornado.radius(TornadoConfig, level)
	local height = radius * TornadoConfig.Forms[Tornado.form(TornadoConfig, level)].Height
	local eye = camera.CFrame.Position
	local base = root.Position - Vector3.new(0, TornadoConfig.RootToGround, 0)
	-- pontos da parte visível do funil (meio e topo); o pé fica de fora
	local side = camera.CFrame.RightVector * (radius * cfg.SideSpread)
	local high = base + Vector3.new(0, height * cfg.HighSample, 0)
	local samples = { base + Vector3.new(0, height * cfg.LowSample, 0), high, high - side, high + side }
	local stops = {}
	for i, sample in samples do
		local offset = sample - eye
		local length = offset.Magnitude
		stops[i] = eye + offset * (math.max(length - radius * cfg.EndTrim, 0) / math.max(length, 1e-3))
	end
	local middle = (eye + base) / 2
	local flat = Vector3.new(base.X - eye.X, 0, base.Z - eye.Z).Magnitude
	local reach = flat / 2 + radius * cfg.SideSpread + cfg.Margin + cfg.ExitMargin
	for _, id in SpatialGrid.queryCircle(grid, middle.X, middle.Z, reach) do
		local entry = entries[id]
		local extra = if active[entry] then cfg.ExitMargin else 0
		local under = entry.CFrame:PointToObjectSpace(base)
		local hits = 0
		for _, stop in stops do
			if blocks(entry, eye, stop, extra) then
				hits += 1
			end
		end
		local eyeNear = blocks(entry, eye, eye, cfg.Margin + extra)
		local underTornado = math.abs(under.X) <= entry.Half.X and math.abs(under.Z) <= entry.Half.Z
		if Occlusion.shouldFade(eyeNear, underTornado, hits, cfg.MinHits) then
			entry.Blocking = true
			active[entry] = true
		end
	end
	for entry in active do
		collect(entry)
	end
end

function OcclusionFade.start()
	task.spawn(function()
		local buildings = Workspace:WaitForChild("City"):WaitForChild("Buildings")
		-- o modelo muda de pasta (Buildings <-> Targets): só sai quando deixa a cidade
		buildings.DescendantAdded:Connect(function(d)
			if d:IsA("Model") then
				add(d)
			end
		end)
		buildings.DescendantRemoving:Connect(function(d)
			if d:IsA("Model") and ids[d] then
				task.defer(function()
					if not d:IsDescendantOf(buildings) then
						remove(d)
					end
				end)
			end
		end)
		for _, d in buildings:GetDescendants() do
			if d:IsA("Model") then
				add(d)
			end
		end

		local elapsed = 0
		RunService.PreRender:Connect(function(dt)
			elapsed += dt
			if elapsed >= cfg.Interval then
				elapsed = 0
				check()
			end
			local step = dt / cfg.FadeSeconds
			for entry in active do
				local goal = if entry.Blocking then 1 else 0
				entry.Alpha += math.clamp(goal - entry.Alpha, -step, step)
				paint(entry)
				if entry.Alpha <= 0 and not entry.Blocking then
					active[entry] = nil
					table.clear(entry.Touched)
				end
			end
		end)
	end)
end

return OcclusionFade
